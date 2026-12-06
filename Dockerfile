# replaced python:3.11-slim : Debian-based image (several CVEs caught by Trivy)
FROM python:3.11-alpine 

WORKDIR /app

COPY requirements.txt .

# upgrades alpine packages to latest versions (to fix zlib vuln)
RUN apk update && apk upgrade

# upgrade setuptools - contains vulns in packages (jaraco.context & wheel)
RUN pip install --no-cache-dir pip==26.3 setuptools==84.2.1 wheel==0.48.0

RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# create and switch to new user to run commands - no root for security measures
RUN adduser -D appuser
USER appuser

CMD ["fastapi", "run", "app.py"]
