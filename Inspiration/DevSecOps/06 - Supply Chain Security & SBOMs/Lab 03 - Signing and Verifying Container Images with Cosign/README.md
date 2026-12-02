# Lab 3 – Signing and Verifying Container Images with Cosign

In Lab 2 you created **automatic SBOMs**.
That gave you **visibility**.

Now we add **integrity and authenticity**.

You will:

* sign a container image
* prove who built it
* verify the image before use
* detect tampering automatically

This creates **cryptographic trust** in your supply chain.

---

## Goal

By the end of this lab, you will be able to:

* sign a container image
* understand what is actually being signed
* verify signatures before running an image
* see verification fail for unsigned or modified images
* understand why tags cannot be trusted

---

## Part A – Understanding What Signing Really Means

Before touching tools, understand the principle.

Signing does NOT mean:

* trusting a tag
* trusting a registry name
* trusting metadata

Signing means:

> You certify the exact image contents by signing its digest.

That digest changes if even one byte changes.

So signing creates **tamper evidence**.

---

## Part B – Install Cosign

Cosign is preinstalled in our VM.

### Step 1. Verify whether Cosign is installed

```bash
cosign version
```

If installed, continue.

If not, install it:

Linux example:

```bash
curl -sSL https://github.com/sigstore/cosign/releases/latest/download/cosign-linux-amd64 -o /usr/local/bin/cosign
chmod +x /usr/local/bin/cosign
```

Verify:

```bash
cosign version
```

---

## Part C – Build and Push a Container Image

You must sign an image that exists in a registry.
Cosign signs **registry images**, not only local ones.

### Step 2. Build your image

From our recent project root folder:

```bash
docker build -t sbom-demo-image .
```

### Step 3. Tag it for your registry

Example for GitHub Container Registry:

```bash
docker tag sbom-demo-image ghcr.io/<your-username>/sbom-demo-image:latest
```

Login:

```bash
docker login ghcr.io
```

Push:

```bash
docker push ghcr.io/<your-username>/sbom-demo-image:latest
```

---

## Part D – View the Image Digest

Run:

```bash
docker inspect ghcr.io/<your-username>/sbom-demo-image:latest --format='{{.Id}}'
```

You will see:

```
sha256:abcdef12345....
```

That digest represents the exact binary contents.

This is what you will sign.

Not the tag.
Not the name.
Not the version.
Only the digest.

---

## Part E – Sign the Image (Keyless Signing)

Now you will sign using **Cosign keyless mode**, which is backed by your identity.

Run:

```bash
cosign sign ghcr.io/<your-username>/sbom-demo-image:latest
```

You may be prompted to authenticate.
Follow the instructions.

Cosign will:

* obtain a short lived certificate
* embed your identity into the signature
* store the signature next to the image in the registry

No private keys to manage.
No secrets to leak.

---

## Checkpoint 1

You should see success output including your identity.

At this point:

* The image is signed
* The signature is stored in the registry
* The digest is bound to your identity

---

## Part F – Verify the Signed Image

Now verify the image.

Run:

```bash
cosign verify \
    --certificate-identity <your-email-address> \
    --certificate-oidc-issuer https://accounts.google.com \
    ghcr.io/<your-username>/sbom-demo-image:latest
```

Expected result:

* verification success
* certificate details
* identity information

You have now proven:

* this image was signed
* the signature is valid
* the contents match the digest

---

## Part G – Verify an Unsigned Image (Expected Failure)

Now test verification on an unsigned image.

Example:

```bash
cosign verify nginx:latest
```

Expected output:

* verification failure
* no signatures found

This proves **unsigned artifacts are untrusted by default**.

---

## Part H – Modify the Image and Break Trust

Now you will see why signing matters.

1. Pull your signed image

```bash
docker pull ghcr.io/<your-username>/sbom-demo-image:latest
```

2. Run it interactively

```bash
docker run -it ghcr.io/<your-username>/sbom-demo-image:latest bash
```

3. Inside the container, modify something

```bash
echo "tamper" > /tampered.txt
exit
```

4. Commit the modified image

```bash
docker ps -a
docker commit <container-id> ghcr.io/<your-username>/sbom-demo-image:tampered
docker push ghcr.io/<your-username>/sbom-demo-image:tampered
```

5. Verify the modified image

```bash
cosign verify \
    --certificate-identity <your-email-address> \
    --certificate-oidc-issuer https://accounts.google.com \
    ghcr.io/<your-username>/sbom-demo-image:tampered
```

Expected:

**Verification fails**

Because:

* contents changed
* digest changed
* signature does not match

You just proved:

> Cryptographic signatures detect tampering instantly.

---

## Part I – Why This Belongs Before Deployment

Verification must run:

* in CI before artifact promotion
* in CD before deployment
* inside Kubernetes admission controllers
* anywhere artifacts are consumed

If verification fails, the artifact must never run.

---

## Part J – Connecting This Back to SBOMs

Now you have:

| Control      | Purpose                           |
| ------------ | --------------------------------- |
| SBOM         | What is inside the software       |
| Signing      | Who produced the software         |
| Verification | Can I trust and use this software |

All three are required together.

---

## Security Principle Introduced

### Trust must be cryptographically enforced

Human trust does not scale.
Policy trust can be bypassed.
Cryptographic trust is verifiable and automatic.

---

# Key Takeaways

* SBOMs alone do not prove authenticity
* Signing binds identity to an exact image digest
* Cosign stores signatures in the registry
* Verification checks identity and integrity
* Unsigned images should be treated as untrusted
* Any modification breaks the signature
