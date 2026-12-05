FROM ubuntu:latest
LABEL authors="Petko"

ENTRYPOINT ["top", "-b"]