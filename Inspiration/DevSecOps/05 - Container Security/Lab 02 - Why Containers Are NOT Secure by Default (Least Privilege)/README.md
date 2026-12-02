# Lab 02 – Why Containers Are NOT Secure by Default (Least Privilege)

In this lab, you’ll see a **dangerous default** used by many container images:

> Containers often run as **root**.

We will:
- run a container with default settings
- prove it runs as root
- perform actions that should feel *too powerful*
- fix it by running as a non-root user

---

## **Goal**

Understand:
- why running containers as root is dangerous
- what **least privilege** means for containers
- how a small Dockerfile change reduces risk

---

## **Step 0 – Clean Start**

```bash
docker ps -aq | xargs -r docker rm -f
````

---

## **Step 1 – Run a Container With Defaults**

We’ll use a common image again.

```bash
docker run --rm -it node:18 bash
```

Inside the container, run:

```bash
whoami
id
```

### **Checkpoint 1**

Answer:

* Which user are you?
* Is it root?

Yes — **root**.

This is the default for many images.

---

## **Step 2 – Do Something That Should Feel Wrong**

Still inside the container, try:

```bash
touch /root-owned-file.txt
ls -l /root-owned-file.txt
```

Now try writing to system locations:

```bash
touch /etc/hacked.conf
ls -l /etc/hacked.conf
```

### **Checkpoint 2**

Ask yourself:

* Should an application container be able to do this?
* What if an attacker gets the ability to execute vulnerable code?

Exit the container:

```bash
exit
```

---

## **Step 3 – Why This Is a Security Problem**

When a container runs as root:

* any app bug = root access *inside the container*
* attackers can:

    * modify system files
    * install tools
    * prepare persistence
* container escapes become **much more dangerous**

Important idea:

> Root inside a container is not “safe root”.

---

## **Step 4 – Create a Non-Root Image**

Now we fix this **properly**.

Create a file called `Dockerfile`:

```dockerfile
FROM node:18-alpine

# Create a non-root user
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# Switch to non-root user
USER appuser

CMD ["node"]
```

Build it:

```bash
docker build -t lab3-nonroot .
```

---

## **Step 5 – Run the Fixed Container**

```bash
docker run --rm -it lab3-nonroot sh
```

Inside:

```bash
whoami
id
```

### **Checkpoint 3**

Answer:

* Are you root anymore?
* What changed?

---

## **Step 6 – Try the Same “Bad” Actions**

Still inside the container:

```bash
touch /etc/should-fail.conf
```

You should see a **permission denied** error.

Now try:

```bash
touch /home/appuser/ok.txt
ls -l /home/appuser/ok.txt
```

### **Checkpoint 4**

Observe:

* You can write where needed
* You cannot modify system files

This is **least privilege working correctly**.

Exit:

```bash
exit
```

---

## **What Just Happened**

You didn’t:

* add security tools
* add scanners
* add policies

You only:

* changed the **user**

And suddenly:

* less damage possible
* smaller blast radius
* safer defaults

---

## **Security Principle Introduced**

### **Least Privilege**

> A container should run with
> **only the permissions it needs — nothing more**.

---

## **Key Takeaways**

* Many images run as root by default
* Root containers amplify impact of attacks
* Non-root containers:

    * limit file access
    * reduce damage
    * are easy to implement
* Least privilege starts **inside the image**
