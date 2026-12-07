#!/usr/bin/env python3
"""
server/app.py

Lightweight Flask API to expose enrollment and recognition for the existing
insightface-based pipeline in this project. This is a development prototype
meant for local testing or deployment to a container host (Cloud Run, VM).

Endpoints:
  GET /health
  POST /enroll   -> multipart form: userId, file
  POST /recognize-> multipart form: file OR JSON {"fileUrl":"https://..."}

Uploaded photos are saved under server_uploads/{userId}/ and embeddings are
persisted in server_models/user_embeddings.pkl. The script also writes a
models/face_db_centroids.pkl so other scripts in this repo can reuse centroids.

Security: this example does NOT implement auth or rate-limiting. Add auth and
ACLs before exposing to public.
"""

import os
import uuid
import pickle
from pathlib import Path
from typing import Tuple

from flask import Flask, request, jsonify
import firebase_admin
from firebase_admin import auth as firebase_auth
from firebase_admin import credentials as firebase_creds
import numpy as np
import cv2
import requests
from werkzeug.utils import secure_filename

try:
    from insightface.app import FaceAnalysis
except Exception:  # insightface missing in some dev environments
    FaceAnalysis = None


ROOT = Path(__file__).resolve().parents[1]
UPLOAD_DIR = ROOT / "server_uploads"
MODELS_DIR = ROOT / "server_models"
EMB_PATH = ROOT / "server" / "embeddings_buffalo_s.pkl"
CENT_PATH = ROOT / "server" / "models" / "face_db_centroids.pkl"
USER_DB = MODELS_DIR / "user_embeddings.pkl"

os.makedirs(UPLOAD_DIR, exist_ok=True)
os.makedirs(MODELS_DIR, exist_ok=True)


def l2n(v: np.ndarray, eps: float = 1e-12) -> np.ndarray:
    v = v.astype(np.float32)
    return v / (np.linalg.norm(v) + eps)


def load_initial_db() -> Tuple[np.ndarray, np.ndarray, dict]:
    """Load prebuilt DBs included in repository, merge with persisted user DB.

    Returns: (labels, centroids, user_db_map)
    """
    labels = np.array([], dtype=object)
    cents = np.zeros((0, 512), dtype=np.float32)
    user_db = {}

    # 1) load existing centroids model if present
    if CENT_PATH.exists():
        db = pickle.loads(CENT_PATH.read_bytes())
        labels = np.array(db.get("labels", []), dtype=object)
        cents = db.get("centroids", np.zeros((0, 512))).astype(np.float32)

    # 2) fallback: use embeddings file in repo
    elif EMB_PATH.exists():
        db = pickle.loads(EMB_PATH.read_bytes())
        names = np.array(db.get("names", []), dtype=object)
        embs = db.get("embs")
        if embs is not None and len(embs) > 0:
            uniq = sorted(set(names.tolist()))
            cents_list = []
            for lab in uniq:
                V = embs[names == lab]
                if len(V) == 0:
                    continue
                cents_list.append(l2n(V.mean(0)))
            if cents_list:
                labels = np.array(uniq, dtype=object)
                cents = np.vstack(cents_list).astype(np.float32)

    # 3) merge with persisted DB (if server was used previously)
    if USER_DB.exists():
        user_db = pickle.loads(USER_DB.read_bytes())
        if user_db:
            # Recompute centroids from persisted user embeddings (override previous)
            labs = []
            cents_list = []
            for uid, arrs in user_db.items():
                if not arrs:
                    continue
                arr = np.vstack(arrs).astype(np.float32)
                labs.append(uid)
                cents_list.append(l2n(arr.mean(0)))
            if cents_list:
                labels = np.array(labs, dtype=object)
                cents = np.vstack(cents_list).astype(np.float32)

    return labels, cents, user_db


app = Flask(__name__)

# Try to initialize firebase admin SDK for token verification. If a service
# account key path is provided via FIREBASE_SERVICE_ACCOUNT env var we'll use it,
# otherwise attempt default credentials (GCP runtime or ADC).
try:
    if os.environ.get('FIREBASE_SERVICE_ACCOUNT'):
        cred_path = os.environ['FIREBASE_SERVICE_ACCOUNT']
        cred = firebase_creds.Certificate(cred_path)
        firebase_admin.initialize_app(cred)
    else:
        # application default credentials (useful on Cloud Run / GCE)
        firebase_admin.initialize_app()
    _FIREBASE_AVAILABLE = True
except Exception as exc:  # pragma: no cover - best-effort failover for local dev
    print(f"[WARN] firebase-admin init failed: {exc}")
    _FIREBASE_AVAILABLE = False


def _verify_id_token_from_request():
    """Return decoded token dict if valid, otherwise raise an error tuple.

    Returns (decoded_token, None) on success or (None, (status_code, message)) on failure.
    """
    if not _FIREBASE_AVAILABLE:
        return None, (401, 'firebase-admin not initialized on server')

    auth_header = request.headers.get('Authorization') or request.headers.get('authorization')
    if not auth_header:
        return None, (401, 'Authorization header missing')
    parts = auth_header.split(' ')
    if len(parts) != 2 or parts[0].lower() != 'bearer':
        return None, (401, 'Authorization header format must be: Bearer <TOKEN>')
    id_token = parts[1]
    try:
        decoded = firebase_auth.verify_id_token(id_token)
        return decoded, None
    except Exception as e:
        return None, (401, f'invalid token: {e}')

# prepare insightface if available
if FaceAnalysis is None:
    model = None
    print("[WARN] insightface not installed — recognition endpoints will not work until it's available")
else:
    model = FaceAnalysis(name="buffalo_s")
    try:
        model.prepare(ctx_id=0, det_size=(448, 448))
    except Exception:
        model.prepare(ctx_id=-1, det_size=(448, 448))

# locals hold the current centroids/labels/DB map
LABELS, CENTS, USER_DB_MAP = load_initial_db()


def compute_embedding_from_image_bytes(img_bytes: bytes):
    arr = np.frombuffer(img_bytes, dtype=np.uint8)
    img = cv2.imdecode(arr, cv2.IMREAD_COLOR)
    if img is None:
        return None, "invalid image"
    rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    if model is None:
        return None, "model-not-loaded"
    faces = model.get(rgb)
    if not faces:
        return None, "no-face"
    # pick largest face
    f = max(faces, key=lambda a: (a.bbox[2] - a.bbox[0]) * (a.bbox[3] - a.bbox[1]))
    emb = l2n(f.embedding)
    return emb, None


def persist_user_db():
    USER_DB.write_bytes(pickle.dumps(USER_DB_MAP))


def update_centroids_from_user_db():
    global LABELS, CENTS
    labs = []
    cents_list = []
    for uid, arrs in USER_DB_MAP.items():
        if not arrs:
            continue
        arr = np.vstack(arrs).astype(np.float32)
        labs.append(uid)
        cents_list.append(l2n(arr.mean(0)))
    if cents_list:
        LABELS = np.array(labs, dtype=object)
        CENTS = np.vstack(cents_list).astype(np.float32)
        # persist to models/face_db_centroids.pkl (so repo tools can reuse it)
        os.makedirs(ROOT / "server" / "models", exist_ok=True)
        (ROOT / "server" / "models" / "face_db_centroids.pkl").write_bytes(pickle.dumps({"labels": LABELS, "centroids": CENTS}))


@app.route("/health")
def health():
    return jsonify({"ok": True, "model_loaded": model is not None, "labels": int(LABELS.size)}), 200


@app.route("/enroll", methods=["POST"])
def enroll():
    user_id = request.form.get("userId")
    file = request.files.get("file")
    # Verify ID token from Authorization header and ensure the token uid matches the provided userId
    decoded, err = _verify_id_token_from_request()
    if err:
        code, msg = err
        return jsonify({"error": msg}), code
    token_uid = decoded.get('uid')
    if token_uid != user_id:
        return jsonify({"error": "token uid mismatch"}), 403
    if not user_id or file is None:
        return jsonify({"error": "userId and file are required"}), 400

    safe = secure_filename(file.filename)
    filename = f"{uuid.uuid4().hex}_{safe}"
    user_dir = UPLOAD_DIR / str(user_id)
    os.makedirs(user_dir, exist_ok=True)
    local_path = user_dir / filename
    file.save(str(local_path))

    emb, err = compute_embedding_from_image_bytes(local_path.read_bytes())
    if err:
        # keep the saved image for inspection
        return jsonify({"status": "error", "message": err}), 200

    # append to persisted user map
    USER_DB_MAP.setdefault(user_id, []).append(emb.astype(np.float32))
    persist_user_db()
    update_centroids_from_user_db()

    return jsonify({"status": "ok", "userId": user_id, "path": str(local_path)}), 200


@app.route("/recognize", methods=["POST"])
def recognize():
    # Accept multipart form file OR JSON {fileUrl: ...}
    if "file" in request.files:
        data = request.files["file"].read()
    else:
        payload = request.get_json(silent=True) or {}
        file_url = payload.get("fileUrl")
        if not file_url:
            return jsonify({"error": "file or fileUrl required"}), 400
        try:
            r = requests.get(file_url, timeout=15)
            r.raise_for_status()
            data = r.content
        except Exception as ex:
            return jsonify({"error": f"download failed: {ex}"}), 400

    # require a valid id token (any authenticated user can call recognize)
    decoded, err = _verify_id_token_from_request()
    if err:
        code, msg = err
        return jsonify({"error": msg}), code

    emb, err = compute_embedding_from_image_bytes(data)
    if err:
        return jsonify({"status": "no_face", "message": err}), 200

    if CENTS is None or CENTS.size == 0:
        return jsonify({"status": "no_centroids"}), 200

    sims = np.dot(emb, CENTS.T)
    idx = int(np.argmax(sims))
    score = float(sims[idx])
    label = str(LABELS[idx]) if score >= 0.45 else None
    return jsonify({"status": "match" if label else "no_match", "label": label, "score": score}), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 8080)), debug=True)
