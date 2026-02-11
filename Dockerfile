FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY src/ ./src/

EXPOSE 80

ENV AWS_REGION=us-east-1
ENV LOG_GROUP_NAME=/aws/ecs/animal-topic-api
ENV LOG_LEVEL=INFO

CMD ["python", "-m", "flask", "--app", "src.app", "run", "--host", "0.0.0.0", "--port", "80"]
