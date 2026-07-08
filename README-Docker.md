
---

# **Docker Compose for Condeco CLI**

This project provides a **Docker Compose** setup for running the **Condeco CLI** application inside a container with cron jobs.

---

## **Table of Contents**
- [Building the Image](#building-the-image)
- [Running the Application](#running-the-application)

---

## **Building the Image**

To build the Docker image, run the following command in the root directory of the project:

```bash
docker compose build
```

This will:
- Use the `Dockerfile` to build the **Condeco CLI** application for `linux-x64`.
- Install necessary dependencies like **cron**.

---

## **Running the Application**

After building the image, you can start the application with Docker Compose:

```bash
docker compose up # run in the foreground or
docker compose up -d # run as a daemon
```

This will:
- Start the **Condeco CLI** application.
- Run the cron job at 23:58 on Sundays as configured in the `entrypoint.sh` file.

The container will keep running and logging output to Docker's logs.

---

## **Viewing Logs**

To view logs from the container, use:

```bash
docker compose logs -f
```

This will show the cron job's output and any other logs.

---

### **Stopping the Application**

To stop the application, run:

```bash
docker compose down
```
