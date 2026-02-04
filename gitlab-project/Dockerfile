FROM python:3.9-slim
WORKDIR /app
COPY tornado-server/requirements.txt /app/
RUN pip install --no-cache-dir -r requirements.txt

COPY tornado-server/ /app/
EXPOSE 8080

CMD ["python", "-m", "addrservice.tornado.server", "-c", "configs/addressbook-local.yaml", "-p", "8080"]