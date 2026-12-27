# BJJ Video Hosting — container image for self-hosting (e.g. on your PC).
# Python 3.12 + ffmpeg; all data lives in /data (mount a volume there).
FROM python:3.12-slim

# ffmpeg powers transcoding, the 480p proxy, and keyframe extraction. The app
# prefers a system ffmpeg and probes by parsing `ffmpeg -i`, so ffprobe isn't
# needed — but the full package is more capable and faster than the bundled
# fallback binary.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install deps first so code changes don't bust the dependency layer.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

# SQLite database, uploads, and in-flight transcode work all live under here;
# docker-compose mounts a volume so it survives restarts and upgrades.
ENV DATA_DIR=/data
VOLUME ["/data"]
EXPOSE 8000

# One gunicorn worker with threads: a single in-process background worker
# drains the job pipeline, while threads keep the site responsive during a
# transcode (ffmpeg releases the GIL). The long timeout covers big uploads.
CMD ["gunicorn", "--bind", "0.0.0.0:8000", \
     "--workers", "1", "--threads", "8", "--timeout", "600", \
     "--access-logfile", "-", "app:app"]
