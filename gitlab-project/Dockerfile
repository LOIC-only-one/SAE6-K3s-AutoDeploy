FROM python:3.8-slim

LABEL Name="gitlab-project" \
      Version="1.0.0"

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential gcc python3-dev \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/*

COPY tornado-server/requirements.txt .
RUN pip install --upgrade pip \
 && pip install --no-cache-dir -r requirements.txt

COPY tornado-server/ .
EXPOSE 8080

ENV PYTHONUNBUFFERED=1
ENV APP_PORT=8080
ENV APP_HOST=0.0.0.0
ENV PYTHONPATH=/app

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health')" || exit 1

CMD ["python", "addrservice/tornado/server.py", "--port", "8080", "--config", "./configs/addressbook-local.yaml"]
