# Lab 2 – Generating SBOMs Manually and Automatically with Syft

In Lab 1, you learned **why software supply chains create risk** and **why SBOMs exist**.

Now you will move from theory into practice.

In this lab, you will:

* generate real SBOMs from real container images
* understand what SBOMs reveal
* compare CycloneDX and SPDX formats
* automate SBOM generation inside CI
* enforce SBOM visibility as part of every build

This is your first **end to end SBOM workflow lab**.

---

## Goal

By the end of this lab, you will be able to:

* generate SBOMs locally using Syft
* inspect dependencies inside a container image
* export SBOMs to industry standard formats
* understand the purpose of CycloneDX and SPDX
* configure SBOM generation inside GitHub Actions
* treat SBOMs as mandatory build artifacts

---

## Part A – Install Syft

Syft is an open-source SBOM generator created by Anchore.

### Step 1. Check whether Syft is installed

Run:

```bash
syft version
```

If you see a version number, continue.

If not, install Syft:

```bash
curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /usr/local/bin
```

Verify:

```bash
syft version
```

---

## Part B – Generate Your First SBOM

We will scan a public Python base image.

### Step 2. Pull the image

```bash
docker pull python:3.12
```

### Step 3. Generate an SBOM

```bash
syft python:3.12
```

You will now see:

* system libraries
* Python runtime packages
* installed dependencies

This is your software inventory.

---

## Checkpoint 1

Ask yourself:

1. How many components do you see?
2. How many did you expect?
3. How many come from the OS layer?

The important realization:

> You are already shipping a large software supply chain, even if your app code is small.

---

## Part C – Count How Large The Supply Chain Is

Run:

```bash
syft python:3.12 | wc -l
```

This gives a rough count of how many components exist in the image.

Even basic images typically contain hundreds of components.

---

## Part D – Compare With a Minimal Image

Now test a reduced image.

```bash
docker pull python:3.12-alpine
```

Generate SBOM:

```bash
syft python:3.12-alpine
```

Count again:

```bash
syft python:3.12-alpine | wc -l
```

### Observation

You should see **significantly fewer components**.

Security lesson:

> Smaller images reduce supply chain complexity and risk, not only CVE count.

---

## Part E – Export SBOMs to Standard Formats

So far you have seen human readable SBOM output.

Now you will generate **machine readable SBOMs**.

These formats are consumed by security tools, auditors, customers and regulators.

---

### Step 4. Generate a CycloneDX SBOM

```bash
syft python:3.12 -o cyclonedx-json > sbom-cyclonedx.json
```

CycloneDX focuses on security workflows and dependency graphing.

---

### Step 5. Generate an SPDX SBOM

```bash
syft python:3.12 -o spdx-json > sbom-spdx.json
```

SPDX focuses heavily on licensing and compliance.

---

## Part F – Inspect Both Files

Open `sbom-cyclonedx.json`.

Look for:

* components
* versions
* package URLs
* hashes

Then open `sbom-spdx.json`.

Look for:

* packages
* SPDX identifiers
* declared licenses

Both describe the same software using different structures.

---

## Part G – Format Summary

| Format    | Primary Focus                    |
| --------- | -------------------------------- |
| CycloneDX | Security and DevSecOps workflows |
| SPDX      | Legal and license compliance     |

Most mature organizations generate **both**.

---

# Part H – Why Manual SBOMs Are Not Enough

So far you generated SBOMs yourself.

This is useful for learning, but unsafe in real environments.

Manual SBOMs are:

* inconsistent
* easy to forget
* not guaranteed to match the final build
* hard to trace to a specific version

If SBOM creation depends on humans, eventually it will fail.

That is why SBOMs must be generated automatically during every build.

Which leads us into the second half of this lab.

---

# Part I – Generating SBOMs Automatically in CI

Now you will move SBOM generation into the pipeline so **every build always produces an SBOM automatically.**

This ensures:

* consistency
* traceability
* repeatability
* immutable evidence

---

## Step 6. Create a repo in GitHub
We’ll start directly from the GitHub website.

1. Go to [https://github.com](https://github.com)
2. Create **New repository** with the name `sbom-lab`.
3. Make it **Private**

## Step 6. Ensure you have a Dockerfile

Your repository should contain a simple Dockerfile such as:

```dockerfile
FROM python:3.12-alpine
CMD ["python", "--version"]
```

---

## Step 7. Create a GitHub Actions Workflow

Create the file:

```
.github/workflows/sbom.yml
```

Add:

```yaml
name: Generate SBOM

on:
  push:
    branches:
      - main
  pull_request:

permissions:
  contents: read

jobs:
  sbom:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Build container image
        run: |
          docker build -t sbom-lab-image .

      - name: Generate SBOM with Syft
        uses: anchore/sbom-action@v0.21.0
        with:
          image: sbom-lab-image
          format: cyclonedx-json
          output-file: sbom.json

      - name: Upload SBOM artifact
        uses: actions/upload-artifact@v4
        with:
          name: sbom
          path: sbom.json
```

This pipeline will:

1. Build your image
2. Generate an SBOM using Syft
3. Store the SBOM as a build artifact

---

## Step 8. Commit and Push

```bash
git init
git branch -m main
git add .
git commit -m "Add automated SBOM generation workflow"
git remote add origin https://github.com/<your-username>/sbom-lab
git push -u origin main
```

---

## Step 9. View the Pipeline Run

Go to:

```
GitHub → Actions → Generate SBOM
```

Open the run.

You will see:

* image build logs
* SBOM generation
* an uploaded artifact

Download the artifact and open `sbom.json`.

It should look similar to the SBOM you generated locally.

The difference is:

> This SBOM is now tied to the build that produced the image.

Which means it is trustworthy as supply chain evidence.

---

# Part J – Why CI SBOMs Are Critical

When SBOMs are generated automatically:

* every build has an SBOM
* SBOMs are always current
* audits become trivial
* security tools can rely on them
* incident response becomes fast and accurate

This removes dependency on humans and eliminates guesswork.

---

## Security Principle Introduced

### Automatic inventory is the foundation of secure software delivery

If visibility depends on humans, it is unreliable.
If visibility is built into the pipeline, it becomes trustworthy.

---

# Key Takeaways from Lab 2

* You generated SBOMs manually using Syft
* You compared security focused and license focused SBOM formats
* You saw how large real software supply chains are
* You learned why minimal images reduce risk
* You automated SBOM generation inside CI
* You now treat SBOMs as build artifacts, not documents

This prepares you for the next stage of supply chain security where **integrity and signing are added on top of SBOMs.**