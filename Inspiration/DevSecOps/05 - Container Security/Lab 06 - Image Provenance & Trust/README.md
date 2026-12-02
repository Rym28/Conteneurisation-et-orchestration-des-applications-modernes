# Lab 06 – Image Provenance & Trust (What Are You Really Running?)

In this lab, you’ll learn **why the source of a container image matters**  
and how **tags, digests, and registries** affect security.

This lab focuses on **trust**, not vulnerabilities.

---

## **Goal**

Understand:

- why image provenance matters
- the difference between **tags** and **digests**
- why `latest` is dangerous
- public vs private registries
- how attackers abuse image trust

---

## **Mental Model (Very Important)**

Before we start, remember:

> If you don’t know **who built the image**,  
> you don’t know **what you’re running**.

---

## **Step 1 – Pull an Image Using a Tag**

Pull a very common image:

```bash
docker pull nginx:latest
````

Check what you pulled:

```bash
docker images nginx
```

You’ll see something like:

```
nginx   latest   <image-id>
```

---

## **Step 2 – Understand Why `latest` Is Dangerous**

The tag `latest` means:

* ❌ not the newest version
* ❌ not immutable
* ❌ not guaranteed to be the same tomorrow

It simply means:

> “Whatever the publisher decided was latest at push time.”

---

## **Step 3 – Prove That Tags Are Mutable**

Inspect the image digest:

```bash
docker inspect nginx:latest --format='{{.Id}}'
```

You’ll see a long `sha256:...` value.

That value represents **exact image content**.

Important difference:

| Identifier        | Meaning                    |
|-------------------|----------------------------|
| Tag (`latest`)    | Human-friendly, changeable |
| Digest (`sha256`) | Exact, immutable content   |

---

## **Step 4 – Pull the Same Image by Digest**

Now pull the image **by [Digest](https://hub.docker.com/layers/library/nginx/latest/images/sha256-8c329d819008c669731d333c44c766c1d9de3492beb03f8fc035bb5ef7081000)**:

```bash
docker pull nginx@sha256:<digest-from-the-image-from-link>
```

Check again:

```bash
docker images nginx
```

### **Checkpoint 1**

Questions:

* Did the image ID change?
* Can this image ever change?

<details>
  <summary>💡 Answer:</summary>

> No. Digests are immutable.

</details>

---

## **Step 5 – Why Attackers Love Tags**

Attack scenario:

1. You deploy `nginx:latest`
2. Registry owner updates the tag
3. Your next deployment pulls **new content**
4. You run something you never reviewed

No code change.
No pipeline change.
Different image.

---

## **Step 6 – Official vs Unofficial Images**

Search Docker Hub for an image like `redis`.

You will see:

* **Official image** (verified)
* Many **community images**

Differences:

| Official Image       | Community Image      |
|----------------------|----------------------|
| Maintained by vendor | Maintained by anyone |
| Documented           | Often unclear        |
| Reviewed             | No guarantees        |

Important rule:

> Public images are **code you did not write**.

---

## **Step 7 – Public vs Private Registries**

### **Public Registry**

Examples:

* Docker Hub
* GitHub Container Registry (public)

Risks:

* image poisoning
* tag hijacking
* unknown publishers

### **Private Registry**

Examples:

* GHCR (private)
* ECR / ACR / GCR

Benefits:

* access control
* audit logs
* controlled publishers

Important idea:

> Registries are part of your security boundary.

---

## **Step 8 – Trust Without Verification Is Blind Trust**

If you deploy images using:

```yaml
image: myapp:latest
```

You are trusting:

* the registry
* the publisher
* the tag
* the network
* the build process

Without verification, **none of these are enforced**.

---

## **Step 9 – Best Practices (Container-Only)**

At minimum:

* ❌ avoid `latest`
* ✅ use **versioned tags**
* ✅ prefer **digest pinning**
* ✅ use official images
* ✅ restrict who can push images

Example (good):

```text
nginx@sha256:abcdef...
```

Example (bad):

```text
nginx:latest
```

---

## **Security Principles Reinforced**

### **Immutable Containers**

> If the image changes, it’s a new artifact.

### **Least Privilege (Supply Chain)**

> Not everyone should be allowed to publish images.

### **Trust but Verify**

> Provenance matters as much as vulnerabilities.

---

## **Key Takeaways**

* Tags are mutable, digests are immutable
* `latest` is not safe or predictable
* Image source matters
* Registries are attack surfaces
* Trust must be explicit, not assumed

