# Lab 4 – Secure Dockerfiles (Minimal Images & Multi-Stage Builds)

In this lab, you’ll see how **bad Dockerfiles ship unnecessary tools**  
and how **multi-stage builds remove them**.

No application required.  
We only care about **what gets shipped**.

---

## **Goal**

Understand:
- why build tools don’t belong in production images
- how multi-stage builds reduce attack surface
- how minimal images support secure defaults

---

## **Step 0 – Clean Start**

```bash
docker ps -aq | xargs -r docker rm -f
````

---

## **Step 1 – Create a “Bad” Dockerfile (On Purpose)**

Create a file named `Dockerfile.bad`:

```dockerfile
FROM ubuntu:22.04

# Install build & debug tools
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    gcc \
    make \
    vim \
    && rm -rf /var/lib/apt/lists/*

CMD ["bash"]
```

This image:

* ships a full OS
* includes compilers and editors
* is **not** an application image

Build it:

```bash
docker build -f Dockerfile.bad -t lab4-bad .
```

---

## **Step 2 – Inspect the Bad Image**

Check size:

```bash
docker images lab4-bad
```

Inspect layers:

```bash
docker image history lab4-bad
```

### **Checkpoint 1**

Answer:

* Is the image large?
* Do you see many layers?
* Are tools you don’t need shipped?

---

## **Step 3 – Prove the Tools Exist**

```bash
docker run --rm -it lab4-bad bash
```

Inside the container:

```bash
which gcc
which make
which curl
which vim
```

### **Checkpoint 2**

Important realization:

> These tools are now part of your production attack surface.

Exit:

```bash
exit
```

---

## **Step 4 – Fix It with a Multi-Stage Build**

Now we separate **build tools** from **runtime**.

Create `Dockerfile.good`:

```dockerfile
# -------- Build stage --------
FROM ubuntu:22.04 AS build

RUN apt-get update && apt-get install -y \
    gcc \
    make \
    && rm -rf /var/lib/apt/lists/*

# Fake build output
RUN echo "compiled-binary" > /app-binary

# -------- Runtime stage --------
FROM alpine:3.19

COPY --from=build /app-binary /app-binary

CMD ["sh"]
```

Build it:

```bash
docker build -f Dockerfile.good -t lab4-good .
```

---

## **Step 5 – Compare Image Sizes**

```bash
docker images lab4-bad
docker images lab4-good
```

### **Checkpoint 3**

Answer:

* Which image is smaller?
* Which one ships fewer tools?

---

## **Step 6 – Inspect the Secure Image**

```bash
docker image history lab4-good
```

Run it:

```bash
docker run --rm -it lab4-good sh
```

Inside:

```bash
which gcc
which make
which curl
```

### **Checkpoint 4**

Observe:

* build tools are gone
* minimal shell only
* runtime surface is small

Exit:

```bash
exit
```

---

## **What Just Happened**

You didn’t build an app.

You only:

* changed **how** the image was built

And suddenly:

* fewer binaries
* fewer CVEs
* smaller attack surface

---

## **Why This Matters for Security**

Shipping build tools:

* increases exploitation options
* helps attackers compile malware
* increases CVE count

Multi-stage builds:

* ship only what runs
* enforce immutability
* reduce blast radius

---

## **Security Principles Reinforced**

### **Minimal Base Images**

> Smaller images are easier to secure.

### **Immutable Containers**

> If it’s not needed at runtime,
> it doesn’t belong in the image.

---

## **Key Takeaways**

* Dockerfiles define security posture
* Build tools belong in build stages only
* Multi-stage builds are not optional
* Minimal images reduce risk by default
