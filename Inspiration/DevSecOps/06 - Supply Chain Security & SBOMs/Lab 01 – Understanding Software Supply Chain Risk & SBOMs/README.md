# Lab 1 – Understanding Software Supply Chain Risk and SBOMs

This lab explains **why supply-chain security exists** and **why SBOMs are required** before using tools or automation.

You will not exploit anything.
You will learn **where trust already exists** in your software and why that trust is risky.

This lab builds the **mental model** needed for all later SBOM and signing labs.

---

## Goal

By the end of this lab, you will be able to:

* Explain what the software supply chain is
* Identify hidden trust in modern software
* Describe how supply-chain attacks actually work
* Explain what an SBOM is and what it is not
* Understand why SBOMs are required for visibility

---

## Part A – What Is the Software Supply Chain

Your software is more than your source code.

It also includes:

* base images or operating systems
* runtimes and frameworks
* libraries and transitive dependencies
* package managers
* build systems and CI pipelines
* registries and artifact stores

Together, these form your **software supply chain**.

Key reality:

> You ship far more code than you write.

Most of that code is maintained by others.

---

## Part B – A Simple Practical Check

Pull a very common image:

```bash
docker pull node:18
```

Inspect it:

```bash
docker images node:18
```

You will see a size of **hundreds of megabytes**.

### Reflection

Ask yourself:

* Did I write this code?
* Do I know what all of it does?
* Could I prove what is inside it today?

You already trust this image.
That trust is the attack surface.

---

## Part C – Look Inside the Image

Run the container:

```bash
docker run --rm -it node:18 bash
```

Inspect a few things:

```bash
node --version
npm --version
ls /usr/bin
```

Exit:

```bash
exit
```

What you just saw:

* an operating system
* a runtime
* package managers
* many utilities and libraries

Key realization:

> Your application inherits the trust of everything inside the image.

---

## Part D – How Supply-Chain Attacks Work

A common attack pattern:

1. A dependency, registry, or build system is compromised
2. Malicious code is introduced upstream
3. You update or rebuild normally
4. You ship the attacker’s code

Your source code never changed.

Supply-chain attacks succeed because they target **trusted components**, not your logic.

---

## Part E – The Visibility Problem

Most teams cannot clearly answer:

* What is inside our software?
* Which versions are we running?
* Where did each component come from?
* Has anything changed since build?

Security rule:

> You cannot secure what you cannot see.

This lack of visibility is the core problem.

---

## Part F – What Is an SBOM

An **SBOM (Software Bill of Materials)** is:

> A structured inventory of everything inside a software artifact.

It lists:

* components
* versions
* relationships
* identifiers

Think of it as an ingredient list for software.

SBOMs provide **facts**, not opinions.

---

## Part G – What an SBOM Is Not

An SBOM is not:

* a vulnerability scan like sast(semgrep or ) of sca(snyk)
* a security assessment
* a risk judgment
* proof of safety

It does not tell you **if something is bad**.
It tells you **what exists**.

Other tools use that information.

---

## Part H – Why Scanners Depend on SBOMs

To find vulnerabilities, scanners must know:

* which components exist
* their versions
* where they are used

That data comes from an inventory.

That inventory is an SBOM.

| Tool | Purpose            |
| ---- | ------------------ |
| SBOM | What is inside     |
| Scan | What is vulnerable |

---

## Part I – Why Dependency Files Are Not Enough

Files like:

* `package.json`
* `requirements.txt`

only show **direct dependencies**.

They usually miss:

* transitive dependencies
* OS packages
* shared libraries
* container-level components

An SBOM captures all of it.

---

## Part J – Why SBOMs Matter Without CVEs

Scenario:

* A library is later found malicious
* No CVE existed at the time
* Leadership asks if you are affected

With SBOMs:

* you search instantly
* you know exactly where it is used

Without SBOMs:

* you guess
* you rebuild blindly
* you lose time

SBOMs improve **incident response and accountability**.

---

## Part K – Quick Reality Check

Answer honestly for one of your projects:

* Can you list every dependency?
* Every transitive dependency?
* Every system library?
* Could you do it under incident pressure?

Most teams cannot.

That is why SBOMs exist.

---

## Part L – Where SBOMs Fit

SBOMs are usually:

* generated automatically during builds
* stored with artifacts
* consumed by security and audit systems

They support:

* vulnerability analysis
* incident response
* compliance
* customer trust

They are **evidence**, not documentation.

---

## Key Takeaways

* Modern software relies heavily on external components
* Supply-chain attacks exploit trust, not source code
* You ship far more code than you write
* SBOMs provide complete software inventory
* SBOMs are not scanners or risk engines
* Vulnerability detection depends on SBOM data
* Visibility is the foundation of supply-chain security