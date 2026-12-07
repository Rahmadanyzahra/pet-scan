FROM python:3.10-slim

# Install OS packages needed by OpenCV / InsightFace native deps
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    libgl1 \
    libglib2.0-0 \
    wget \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# copy server files
COPY ./server /app

# Install PyPI deps
COPY ./server/requirements.txt ./requirements.txt
RUN pip install --upgrade pip && pip install -r requirements.txt

EXPOSE 8080

CMD ["gunicorn", "app:app", "--bind", "0.0.0.0:8080", "--workers", "1"]
