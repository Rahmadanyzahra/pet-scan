# PetScan — face-recognition server (prototype)

Folder `/server` provides a small Flask prototype wrapping the existing
insightface-based embedding/centroid pipeline that's already in the repo.

What is included
- `app.py` — Flask API with endpoints `/enroll` and `/recognize` (local file upload or remote fileUrl). Stores uploads under `server_uploads/` and persists user embeddings in `server_models/user_embeddings.pkl`.
- `requirements.txt` — Python dependencies for local run or container builds.
- `Dockerfile` — container image for quick deployment (Cloud Run, VPS).

Quick local run (development)

1. Create a Python virtual environment and install deps:

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r server/requirements.txt
```

2. Ensure the repo has the prebuilt model/embeddings (this repo already contains `server/embeddings_buffalo_s.pkl` and `server/models/face_db_centroids.pkl` used by inference). If you're missing those, run the training scripts in `/server` (see `build_embedding.py` / `build_centroid.py`).

3. Start server (development):

```bash
python server/app.py
```

Server will run at http://localhost:8080

Usage examples

Enroll:

curl -F "userId=alice" -F "file=@/path/to/photo.jpg" http://localhost:8080/enroll

Recognize (multipart upload):

curl -F "file=@/path/to/photo.jpg" http://localhost:8080/recognize

Recognize (URL):

curl -X POST -H "Content-Type: application/json" -d '{"fileUrl":"https://example.com/my.jpg"}' http://localhost:8080/recognize

Notes and next steps
- This implementation is a starting prototype and keeps simple pickle-backed persistence. For production you should:
  - Use a proper database for embeddings (Postgres / Firestore) or a vector DB (FAISS / Milvus) for scale
  - Put the images in cloud storage (GCS / S3) and grant restricted access
  - Add authentication (Firebase Auth / JWT) to protect endpoints
  - Add tests, logging and monitoring

  Cloud Run deployment & securing the API
  -------------------------------------
  This section outlines how to deploy the server to Cloud Run and require Firebase ID token verification.

  1. Build & push container (gcloud):

  ```bash
  # from repo root
  gcloud builds submit --tag gcr.io/YOUR_PROJECT_ID/petscan-recog:latest
  gcloud run deploy petscan-recog --image gcr.io/YOUR_PROJECT_ID/petscan-recog --platform managed --region YOUR_REGION --allow-unauthenticated
  ```

  2. Configure Firebase Admin credentials on the Cloud Run service (recommended):
    - Create a GCP service account and give it permission to access Cloud Storage (if server will read images from GCS).
    - Generate a JSON key and save it locally.
    - In Cloud Run settings, under "Variables & Secrets" set `FIREBASE_SERVICE_ACCOUNT` to the path or use Secret Manager to store the JSON and expose path.

  3. Require auth inside the app — we verify Firebase ID tokens in `app.py`.
    - The server expects an HTTP header `Authorization: Bearer <ID_TOKEN>` carrying a Firebase ID Token obtained by `FirebaseAuth.currentUser.getIdToken()` (client). The server will verify token signatures and decode the token using the Firebase Admin SDK.
    - For enroll requests the server also enforces that the token `uid` matches the `userId` form field.

  4. (Optional) Restrict Cloud Run invocations using IAM, or keep public and rely on token verification inside the service.

  Important: Always use HTTPS and be careful with public access — verifying ID tokens in the service is essential if you allow unauthenticated access at the Cloud Run layer.

  Flutter / emulator notes
  ----------------------
  - If you run the server on your development machine and test the Android emulator, use the host IP `10.0.2.2` (the Android emulator maps `10.0.2.2` to the host loopback). Example base: `http://10.0.2.2:8080`.
  - For iOS simulator you can use `http://localhost:8080`.
