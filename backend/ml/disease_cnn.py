"""
PyTorch Plant Disease Detection Pipeline
----------------------------------------
Integrates the 39-class PyTorch CNN architecture from:
  https://huggingface.co/gopalkumr/Plant-disease-detection

Improvements implemented:
  A. Plant-level logit masking + renormalization (eliminates cross-plant confusion)
  B. Pre-inference image quality gate (Laplacian blur variance, brightness, min resolution)
  C. Soft HSV vegetal tissue detection + largest-contour auto-crop with padding
  D. Consistent RGB + EXIF orientation normalization (ImageOps.exif_transpose) +
     verified normalization matching training code (TF.to_tensor [0, 1] by default,
     with configurable ImageNet mean/std support for fine-tuned checkpoints)
  E. Batched 4-view Test-Time Augmentation (TTA), Top-3 predictions, <60% uncertainty flag,
     and healthy-vs-disease confidence margin check
"""

import io
import json
import logging
import shutil
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import cv2
import joblib
import numpy as np
from PIL import Image, ImageOps

from config import Config

logger = logging.getLogger(__name__)

_torch = None
_nn = None
_torch_load_attempted = False


def _ensure_torch():
    global _torch, _nn, _torch_load_attempted
    if _torch is not None:
        return _torch, _nn
    if _torch_load_attempted:
        return None, None
    _torch_load_attempted = True
    try:
        import torch as _t
        import torch.nn as _n

        _torch = _t
        _nn = _n
    except (ImportError, OSError) as err:
        logger.warning(f"PyTorch unavailable ({err}); will use OpenCV/Scikit-Learn fallback classifier.")
        _torch = None
        _nn = None
    return _torch, _nn

# Verified against gopalkumr/Plant-disease-detection app.py & inference.py:
# Original CNN was trained with torchvision.transforms.functional.to_tensor -> [0.0, 1.0] RGB.
# ImageNet mean/std is supported when a fine-tuned checkpoint sets normalize_mode="imagenet".
IMAGENET_MEAN = np.array([0.485, 0.456, 0.406], dtype=np.float32).reshape(3, 1, 1)
IMAGENET_STD = np.array([0.229, 0.224, 0.225], dtype=np.float32).reshape(3, 1, 1)

# Canonical alias mapping between 39-class CNN labels and existing 38-class disease_knowledge.json
KB_CLASS_ALIASES: Dict[str, str] = {
    "Cherry___Powdery_mildew": "Cherry_(including_sour)___Powdery_mildew",
    "Cherry___healthy": "Cherry_(including_sour)___healthy",
    "Corn___Cercospora_leaf_spot Gray_leaf_spot": "Corn_(maize)___Cercospora_leaf_spot_Gray_leaf_spot",
    "Corn___Common_rust": "Corn_(maize)___Common_rust_",
    "Corn___Northern_Leaf_Blight": "Corn_(maize)___Northern_Leaf_Blight",
    "Corn___healthy": "Corn_(maize)___healthy",
    "Tomato___Spider_mites Two-spotted_spider_mite": "Tomato___Spider_mites_Two-spotted_spider_mite",
}

PLANT_DISPLAY_NAMES: Dict[str, Dict[str, str]] = {
    "Apple": {"en": "Apple", "mr": "सफरचंद", "hi": "सेब"},
    "Blueberry": {"en": "Blueberry", "mr": "ब्लूबेरी", "hi": "ब्लूबेरी"},
    "Cherry": {"en": "Cherry", "mr": "चेरी", "hi": "चेरी"},
    "Corn": {"en": "Corn (Maize)", "mr": "मका", "hi": "मक्का"},
    "Grape": {"en": "Grape", "mr": "द्राक्षे", "hi": "अंगूर"},
    "Orange": {"en": "Orange", "mr": "संत्रे", "hi": "संतरा"},
    "Peach": {"en": "Peach", "mr": "पीच", "hi": "आड़ू"},
    "Pepper,_bell": {"en": "Bell Pepper (Capsicum)", "mr": "ढोबळी मिरची", "hi": "शिमला मिर्च"},
    "Potato": {"en": "Potato", "mr": "बटाटा", "hi": "आलू"},
    "Raspberry": {"en": "Raspberry", "mr": "रास्पबेरी", "hi": "रास्पबेरी"},
    "Soybean": {"en": "Soybean", "mr": "सोयाबीन", "hi": "सोयाबीन"},
    "Squash": {"en": "Squash (Gourd)", "mr": "दुधी / भोपळा", "hi": "कद्दू / लौकी"},
    "Strawberry": {"en": "Strawberry", "mr": "स्ट्रॉबेरी", "hi": "स्ट्रॉबेरी"},
    "Tomato": {"en": "Tomato", "mr": "टोमॅटो", "hi": "टमाटर"},
}


def build_disease_cnn(num_classes: int = 39):
    """Builds the 39-class CNN architecture from gopalkumr/Plant-disease-detection/CNN.py."""
    _, nn = _ensure_torch()
    if nn is None:
        raise RuntimeError("PyTorch is unavailable.")

    class DiseaseCNN(nn.Module):
        def __init__(self, n_classes: int = 39):
            super().__init__()
            self.conv_layers = nn.Sequential(
                # Block 1: 224 -> 112
                nn.Conv2d(in_channels=3, out_channels=32, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(32),
                nn.Conv2d(in_channels=32, out_channels=32, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(32),
                nn.MaxPool2d(2),
                # Block 2: 112 -> 56
                nn.Conv2d(in_channels=32, out_channels=64, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(64),
                nn.Conv2d(in_channels=64, out_channels=64, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(64),
                nn.MaxPool2d(2),
                # Block 3: 56 -> 28
                nn.Conv2d(in_channels=64, out_channels=128, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(128),
                nn.Conv2d(in_channels=128, out_channels=128, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(128),
                nn.MaxPool2d(2),
                # Block 4: 28 -> 14 (14 * 14 * 256 = 50176)
                nn.Conv2d(in_channels=128, out_channels=256, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(256),
                nn.Conv2d(in_channels=256, out_channels=256, kernel_size=3, padding=1),
                nn.ReLU(),
                nn.BatchNorm2d(256),
                nn.MaxPool2d(2),
            )
            self.dense_layers = nn.Sequential(
                nn.Dropout(0.4),
                nn.Linear(50176, 1024),
                nn.ReLU(),
                nn.Dropout(0.4),
                nn.Linear(1024, n_classes),
            )

        def forward(self, x):
            out = self.conv_layers(x)
            # Use reshape instead of view so batched TTA / transposed tensors never raise stride errors
            out = out.reshape(-1, 50176)
            return self.dense_layers(out)

    return DiseaseCNN(num_classes)


class QualityGateError(Exception):
    """Raised when an uploaded image fails pre-inference quality or leaf area checks."""

    def __init__(self, code: str, metrics: Optional[Dict[str, Any]] = None):
        self.code = code
        self.metrics = metrics or {}
        super().__init__(code)


class PlantDiseaseEngine:
    """Singleton inference engine wrapping model loading, quality checks, leaf cropping, TTA, and filtering."""

    def __init__(self):
        self.model: Optional[Any] = None
        self.sklearn_model: Optional[Any] = None
        self.classes: List[str] = []
        self.normalize_mode: str = Config.DISEASE_NORMALIZE_MODE
        self.model_source: str = "uninitialized"
        self._load_attempted = False
        self._sklearn_load_attempted = False

    def load_classes(self) -> List[str]:
        if self.classes:
            return self.classes
        classes_path = Path(Config.DISEASE_CLASSES_PATH)
        if classes_path.exists():
            with open(classes_path, "r", encoding="utf-8") as f:
                data = json.load(f)
            if isinstance(data, dict):
                # Support idx->label dicts if provided
                self.classes = [data[str(i)] for i in sorted(map(int, data.keys()))]
            elif isinstance(data, list):
                self.classes = list(data)
        return self.classes

    def ensure_loaded(self) -> bool:
        self.load_classes()
        if self.model is not None:
            return True
        if self._load_attempted:
            return False
        self._load_attempted = True

        torch, _ = _ensure_torch()
        if torch is None:
            return False

        num_classes = len(self.classes) or 39
        finetuned_path = Path(Config.DISEASE_FINETUNED_MODEL_PATH)
        base_path = Path(Config.DISEASE_BASE_MODEL_PATH)

        # Prefer fine-tuned model if available; fall back automatically to original weights
        chosen_path: Optional[Path] = None
        if finetuned_path.is_file():
            chosen_path = finetuned_path
            self.model_source = "finetuned"
        elif base_path.is_file():
            chosen_path = base_path
            self.model_source = "base_hf"
        elif Config.DISEASE_AUTO_DOWNLOAD:
            try:
                from huggingface_hub import hf_hub_download

                logger.info(f"Downloading reference PyTorch weights from {Config.DISEASE_HF_REPO_ID}...")
                downloaded = hf_hub_download(
                    repo_id=Config.DISEASE_HF_REPO_ID,
                    filename="plant_disease_model_1_latest.pt",
                )
                base_path.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(downloaded, base_path)
                chosen_path = base_path
                self.model_source = "base_hf"
            except Exception as dl_err:
                logger.warning(f"Could not auto-download PyTorch CNN weights: {dl_err}")

        if chosen_path is None or not chosen_path.is_file():
            return False

        try:
            checkpoint = torch.load(str(chosen_path), map_location=torch.device("cpu"))
            model = build_disease_cnn(num_classes=num_classes)
            if isinstance(checkpoint, dict) and "state_dict" in checkpoint:
                model.load_state_dict(checkpoint["state_dict"])
                self.normalize_mode = checkpoint.get("normalize_mode", Config.DISEASE_NORMALIZE_MODE)
                if "classes" in checkpoint and isinstance(checkpoint["classes"], list):
                    self.classes = checkpoint["classes"]
            else:
                model.load_state_dict(checkpoint)
                self.normalize_mode = Config.DISEASE_NORMALIZE_MODE

            model.eval()
            self.model = model
            logger.info(
                f"Loaded PyTorch DiseaseCNN ({self.model_source}) from {chosen_path.name} "
                f"[classes={len(self.classes)}, norm={self.normalize_mode}]"
            )
            return True
        except Exception as e:
            logger.exception(f"Failed loading PyTorch model from {chosen_path}: {e}")
            self.model = None
            return False

    def ensure_sklearn_loaded(self) -> bool:
        self.load_classes()
        if self.sklearn_model is not None:
            return True
        if self._sklearn_load_attempted:
            return False
        self._sklearn_load_attempted = True
        pkl_path = Path(Config.DISEASE_BASE_MODEL_PATH).parent / "disease_classifier.pkl"
        if not pkl_path.is_file():
            return False
        try:
            self.sklearn_model = joblib.load(pkl_path)
            self.model_source = "sklearn_fallback"
            return True
        except Exception as e:
            logger.warning(f"Failed loading sklearn fallback classifier: {e}")
            self.sklearn_model = None
            return False

    def list_plants(self, lang: str = "en") -> List[Dict[str, str]]:
        """Derives unique selectable plant crops dynamically from classes.json prefixes."""
        classes = self.load_classes()
        seen = []
        for cls_name in classes:
            if "___" not in cls_name:
                continue
            prefix = cls_name.split("___", 1)[0]
            if prefix not in seen:
                seen.append(prefix)

        plants = []
        for prefix in sorted(seen):
            localized = PLANT_DISPLAY_NAMES.get(prefix, {})
            label = localized.get(lang) or localized.get("en") or prefix.replace(",_", " ").replace("_", " ")
            plants.append({"id": prefix, "label": label})
        return plants

    @staticmethod
    def load_rgb_image(image_bytes: bytes) -> Image.Image:
        """Decodes image bytes into RGB PIL Image, applying EXIF orientation correction."""
        pil_img = Image.open(io.BytesIO(image_bytes))
        # Requirement D: fix phone camera EXIF rotation before cropping/inference
        pil_img = ImageOps.exif_transpose(pil_img)
        return pil_img.convert("RGB")

    @staticmethod
    def build_vegetal_mask(rgb: np.ndarray) -> np.ndarray:
        """
        Requirement C: Soft HSV mask covering green foliage, yellow chlorosis,
        and brown/necrotic diseased spots so diseased leaves aren't rejected.
        """
        hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)
        mask_green = cv2.inRange(hsv, np.array([20, 20, 20]), np.array([95, 255, 255]))
        mask_yellow = cv2.inRange(hsv, np.array([12, 25, 25]), np.array([25, 255, 255]))
        mask_brown = cv2.inRange(hsv, np.array([5, 30, 15]), np.array([20, 255, 210]))
        combined = cv2.bitwise_or(mask_green, cv2.bitwise_or(mask_yellow, mask_brown))
        kernel = np.ones((5, 5), np.uint8)
        combined = cv2.morphologyEx(combined, cv2.MORPH_CLOSE, kernel)
        combined = cv2.morphologyEx(combined, cv2.MORPH_OPEN, kernel)
        return combined

    def check_quality_and_crop(self, pil_img: Image.Image) -> Tuple[Image.Image, Dict[str, Any]]:
        """
        Requirements B & C:
          1. Minimum resolution check
          2. Brightness check (too dark / overexposed)
          3. Blur check via OpenCV Laplacian variance (on normalized scale for megapixel consistency)
          4. Soft plant tissue ratio check + largest-contour auto-crop with padding
        """
        width, height = pil_img.size
        if width < Config.DISEASE_MIN_RESOLUTION or height < Config.DISEASE_MIN_RESOLUTION:
            raise QualityGateError(
                "low_resolution",
                {"width": width, "height": height, "min_required": Config.DISEASE_MIN_RESOLUTION},
            )

        rgb = np.array(pil_img)
        gray = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY)

        # Brightness check
        mean_brightness = float(np.mean(gray))
        if mean_brightness < Config.DISEASE_MIN_BRIGHTNESS:
            raise QualityGateError("too_dark", {"brightness": round(mean_brightness, 1)})
        if mean_brightness > Config.DISEASE_MAX_BRIGHTNESS:
            raise QualityGateError("overexposed", {"brightness": round(mean_brightness, 1)})

        # Normalize dimensions (max side 512) before Laplacian so high-res phone photos compare fairly
        max_dim = max(width, height)
        if max_dim > 512:
            scale = 512.0 / max_dim
            gray_norm = cv2.resize(
                gray,
                (max(1, int(width * scale)), max(1, int(height * scale))),
                interpolation=cv2.INTER_AREA,
            )
        else:
            gray_norm = gray

        blur_variance = float(cv2.Laplacian(gray_norm, cv2.CV_64F).var())
        if blur_variance < Config.DISEASE_MIN_BLUR_VARIANCE:
            raise QualityGateError("blurry", {"blur_variance": round(blur_variance, 2)})

        # Leaf tissue ratio check
        mask = self.build_vegetal_mask(rgb)
        total_pixels = float(rgb.shape[0] * rgb.shape[1])
        leaf_ratio = cv2.countNonZero(mask) / total_pixels

        if leaf_ratio < Config.DISEASE_MIN_LEAF_RATIO:
            raise QualityGateError("low_leaf_area", {"leaf_ratio": round(leaf_ratio, 3)})

        # Auto-crop to largest leaf region with 15% padding if background is substantial
        cropped_pil = pil_img
        did_crop = False
        contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        if contours:
            largest = max(contours, key=cv2.contourArea)
            contour_area = cv2.contourArea(largest)
            if contour_area >= 0.04 * total_pixels:
                x, y, bw, bh = cv2.boundingRect(largest)
                pad_x = int(bw * 0.15)
                pad_y = int(bh * 0.15)
                x1 = max(0, x - pad_x)
                y1 = max(0, y - pad_y)
                x2 = min(width, x + bw + pad_x)
                y2 = min(height, y + bh + pad_y)
                crop_area_ratio = ((x2 - x1) * (y2 - y1)) / total_pixels
                # Crop when it tightens focus meaningfully and preserves adequate resolution
                if crop_area_ratio < 0.85 and (x2 - x1) >= 64 and (y2 - y1) >= 64:
                    cropped_pil = Image.fromarray(rgb[y1:y2, x1:x2])
                    did_crop = True

        metrics = {
            "width": width,
            "height": height,
            "brightness": round(mean_brightness, 1),
            "blur_variance": round(blur_variance, 2),
            "leaf_ratio": round(leaf_ratio, 3),
            "auto_cropped": did_crop,
        }
        return cropped_pil, metrics

    def _preprocess_view(self, pil_img: Image.Image) -> np.ndarray:
        """Resizes view to 224x224 RGB and converts to CHW float32 matching training normalization."""
        resized = pil_img.resize((224, 224), Image.BILINEAR)
        arr = np.asarray(resized, dtype=np.float32).transpose(2, 0, 1) / 255.0
        if self.normalize_mode == "imagenet":
            arr = (arr - IMAGENET_MEAN) / IMAGENET_STD
        return arr

    def _tta_logits(self, pil_img: Image.Image):
        """
        Requirement E: Test-Time Augmentation averaging logits over
        original, horizontal flip, +10 deg, and -10 deg rotations.
        """
        torch, _ = _ensure_torch()
        if torch is None or self.model is None:
            raise RuntimeError("PyTorch runtime unavailable.")
        views = [
            pil_img,
            pil_img.transpose(Image.FLIP_LEFT_RIGHT),
            pil_img.rotate(10, resample=Image.BILINEAR),
            pil_img.rotate(-10, resample=Image.BILINEAR),
        ]
        batch_np = np.stack([self._preprocess_view(v) for v in views], axis=0)
        batch_tensor = torch.from_numpy(batch_np)
        with torch.no_grad():
            logits = self.model(batch_tensor)
        return logits.mean(dim=0)

    def _sklearn_probs(self, pil_img: Image.Image) -> np.ndarray:
        """OpenCV HSV + grayscale feature fallback aligned with train_disease_model.py."""
        rgb = np.array(pil_img)
        bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
        img_resized = cv2.resize(bgr, (224, 224))
        hsv = cv2.cvtColor(img_resized, cv2.COLOR_BGR2HSV)

        hist_h = cv2.calcHist([hsv], [0], None, [16], [0, 180])
        hist_s = cv2.calcHist([hsv], [1], None, [16], [0, 256])
        hist_v = cv2.calcHist([hsv], [2], None, [16], [0, 256])
        cv2.normalize(hist_h, hist_h)
        cv2.normalize(hist_s, hist_s)
        cv2.normalize(hist_v, hist_v)

        gray = cv2.cvtColor(img_resized, cv2.COLOR_BGR2GRAY)
        feats = np.concatenate([
            hist_h.flatten(),
            hist_s.flatten(),
            hist_v.flatten(),
            [float(np.mean(gray)) / 255.0, float(np.std(gray)) / 255.0],
        ]).reshape(1, -1)

        probs = self.sklearn_model.predict_proba(feats)[0]
        clf_classes = list(self.sklearn_model.classes_)
        # Map classifier probabilities onto self.classes order
        mapped = np.zeros(len(self.classes), dtype=np.float64)
        for idx, cls_name in enumerate(self.classes):
            kb_key = to_kb_class_name(cls_name)
            if cls_name in clf_classes:
                mapped[idx] = float(probs[clf_classes.index(cls_name)])
            elif kb_key in clf_classes:
                mapped[idx] = float(probs[clf_classes.index(kb_key)])
        total = mapped.sum()
        if total > 0:
            mapped /= total
        return mapped

    def _resolve_plant_indices(self, plant: Optional[str]) -> List[int]:
        if not plant or plant.strip().lower() in {"", "auto", "all", "not_sure"}:
            return []
        target = plant.strip().lower()
        indices = []
        for idx, cls_name in enumerate(self.classes):
            if "___" not in cls_name:
                continue
            prefix = cls_name.split("___", 1)[0].lower()
            clean_prefix = prefix.replace(",_", " ").replace("_", " ")
            if prefix == target or clean_prefix == target or target in clean_prefix:
                indices.append(idx)
        return indices

    def predict(self, pil_img: Image.Image, plant: Optional[str] = None) -> Dict[str, Any]:
        """
        Runs full quality gate, leaf crop, PyTorch TTA inference (or OpenCV+Scikit-Learn fallback),
        plant masking, Top-3 extraction, and confidence/margin uncertainty evaluation.
        """
        cropped_pil, quality_metrics = self.check_quality_and_crop(pil_img)

        use_torch = self.ensure_loaded() and self.model is not None
        if use_torch:
            torch, _ = _ensure_torch()
            mean_logits = self._tta_logits(cropped_pil)
            global_probs_arr = torch.softmax(mean_logits, dim=0).cpu().numpy()
        elif self.ensure_sklearn_loaded() and self.sklearn_model is not None:
            mean_logits = None
            global_probs_arr = self._sklearn_probs(cropped_pil)
        else:
            raise RuntimeError("Plant disease detection model is unavailable.")

        # Requirement C: Soft background check (never hard-reject on background class alone
        # if vegetal tissue mask already detected healthy/diseased foliage)
        bg_prob = 0.0
        if "Background_without_leaves" in self.classes:
            bg_idx = self.classes.index("Background_without_leaves")
            bg_prob = float(global_probs_arr[bg_idx])
            if (
                bg_prob >= Config.DISEASE_BG_SOFT_THRESHOLD
                and quality_metrics["leaf_ratio"] < 0.25
            ):
                raise QualityGateError(
                    "low_leaf_area",
                    {**quality_metrics, "background_prob": round(bg_prob, 3)},
                )

        # Requirement A: Plant-restricted logit filtering & softmax / renormalization
        plant_indices = self._resolve_plant_indices(plant)
        exclude_bg = [
            i for i, c in enumerate(self.classes) if c != "Background_without_leaves"
        ]

        single_class_forced = False
        if plant_indices:
            candidate_indices = plant_indices
            if len(candidate_indices) == 1:
                single_class_forced = True
        else:
            candidate_indices = exclude_bg

        if use_torch and mean_logits is not None:
            torch, _ = _ensure_torch()
            filtered_probs = torch.softmax(mean_logits[candidate_indices], dim=0).cpu().numpy()
        else:
            sub = global_probs_arr[candidate_indices]
            s = float(sub.sum())
            filtered_probs = (sub / s) if s > 0 else np.full(len(candidate_indices), 1.0 / max(1, len(candidate_indices)))

        scored = [
            (self.classes[idx], float(prob), float(global_probs_arr[idx]))
            for idx, prob in zip(candidate_indices, filtered_probs)
        ]

        scored.sort(key=lambda item: item[1], reverse=True)
        top_class, top_prob, top_global_prob = scored[0]

        # If a plant only had 1 class and global model didn't support it, use global probabilities
        if single_class_forced and top_global_prob < 0.35:
            global_scored = [
                (self.classes[idx], float(global_probs_arr[idx]), float(global_probs_arr[idx]))
                for idx in exclude_bg
            ]
            global_scored.sort(key=lambda item: item[1], reverse=True)
            scored = global_scored
            top_class, top_prob, top_global_prob = scored[0]

        top_3 = [
            {"class_name": cls_name, "confidence": round(prob * 100, 2)}
            for cls_name, prob, _ in scored[:3]
        ]

        # Requirement E: Confidence & healthy-margin uncertainty evaluation
        uncertain = False
        uncertainty_reason = None

        if top_prob < Config.DISEASE_CONFIDENCE_THRESHOLD:
            uncertain = True
            uncertainty_reason = "low_confidence"
        elif "healthy" in top_class.lower():
            # Never output "healthy" confidently if the best disease runner-up is close
            disease_probs = [p for c, p, _ in scored if "healthy" not in c.lower()]
            best_disease_prob = max(disease_probs) if disease_probs else 0.0
            margin = top_prob - best_disease_prob
            if margin < Config.DISEASE_HEALTHY_MARGIN_THRESHOLD:
                uncertain = True
                uncertainty_reason = "small_healthy_margin"

        return {
            "predicted_class": top_class,
            "confidence": top_prob,
            "top_3": top_3,
            "uncertain": uncertain,
            "uncertainty_reason": uncertainty_reason,
            "plant_filter": plant if plant_indices else "auto",
            "background_prob": round(bg_prob, 3),
            "model_source": self.model_source,
            "normalize_mode": self.normalize_mode,
            "quality_metrics": quality_metrics,
        }


_engine_singleton: Optional[PlantDiseaseEngine] = None


def get_disease_engine() -> PlantDiseaseEngine:
    global _engine_singleton
    if _engine_singleton is None:
        _engine_singleton = PlantDiseaseEngine()
    return _engine_singleton


def to_kb_class_name(cnn_class_name: str) -> str:
    """Maps a 39-class CNN label to the canonical key used in disease_knowledge.json."""
    return KB_CLASS_ALIASES.get(cnn_class_name, cnn_class_name)
