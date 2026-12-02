# Lab 04 – Secrets Do NOT Belong in Images

In this lab, you’ll **intentionally leak a secret**, then prove:
- why it cannot be removed
- why rebuilding is the only fix
- how attackers extract secrets from images **without running them**

No application required.  
This lab is 100% about **what you ship**.

---

## **Goal**

Understand:
- why secrets baked into images are permanent leaks
- how image layers expose sensitive data
- the correct mental model for secret handling

---

## **Step 0 – Clean Start**

```bash
docker ps -aq | xargs -r docker rm -f
````

---

## **Step 1 – Create a Leaky Dockerfile (On Purpose)**

Create a file named `Dockerfile.bad`:

```dockerfile
FROM alpine:3.19

# ❌ BAD: secret baked into the image
ENV API_KEY=super-secret-api-key-123

CMD ["sh"]
```

Build it:

```bash
docker build -f Dockerfile.bad -t lab5-bad .
```

---

## **Step 2 – Prove the Secret Exists (At Runtime)**

Run the container:

```bash
docker run --rm -it lab5-bad sh
```

Inside the container:

```bash
echo $API_KEY
```

You will see:

```
super-secret-api-key-123
```

Exit:

```bash
exit
```

### **Checkpoint 1**

The secret is:

* inside the container
* available to any process
* readable by an attacker with shell access

---

## **Step 3 – Extract the Secret WITHOUT Running the Container**

This is the scary part.

Inspect the image:

```bash
docker inspect lab5-bad | grep API_KEY
```

You’ll still see the secret.

Now check the image history:

```bash
docker image history lab5-bad
```

### **Checkpoint 2**

Important realization:

> You don’t need to run the container
> to steal secrets from an image.

---

## **Step 4 – The Correct Way (No Secrets in Images)**

Create a clean Dockerfile `Dockerfile.good`:

```dockerfile
FROM alpine:3.19
CMD ["sh"]
```

Build it:

```bash
docker build -f Dockerfile.good -t lab5-good .
```

Run it **without secrets**:

```bash
docker run --rm -it lab5-good sh
```

Inside:

```bash
echo $API_KEY
```

Nothing is printed.
The image is clean.

Exit:

```bash
exit
```

---

## **Step 5 – Pass Secrets at Runtime (Demonstration Only)**

Run the same image, but inject the secret **at runtime**:

```bash
docker run --rm -it -e API_KEY=runtime-secret-456 lab5-good sh
```

Inside:

```bash
echo $API_KEY
```

Exit:

```bash
exit
```

### **Checkpoint 3**

Notice:

* the image didn’t change
* the secret is not stored anywhere
* stopping the container removes the secret

---

## **What Just Happened**

Bad approach:

* secret baked into image
* secret leaked forever

Good approach:

* image stays clean
* secret exists only at runtime
* rotation is possible

---

## **Security Principle Introduced**

### **No Secrets in Images**

> If a secret is in the image,
> assume it is already compromised.

---

## **Key Takeaways**

* ENV secrets are part of image layers
* Image history exposes secrets
* Secrets cannot be “deleted” from images
* Rebuild + rotate is the only recovery
* Images must be secret-free by design
