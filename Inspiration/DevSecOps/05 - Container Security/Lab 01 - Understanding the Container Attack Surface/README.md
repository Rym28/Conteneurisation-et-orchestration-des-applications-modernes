# Lab 1 – Understanding the Container Attack Surface

In this lab, you’ll see **why container images are not secure by default**.

We will:
- run a normal container
- look inside it
- intentionally discover *too much stuff*
- compare it with a smaller, safer image

---

## **Goal**

Understand this idea:

> Everything inside your container image is shipped to production  
> and becomes part of your attack surface.

---

## **Step 0 – Prerequisites Check**

Make sure Docker works:

```bash
docker version
````

You should see **Client** and **Server** output.

---

## **Step 1 – Pull a Common Image (On Purpose)**

We start with a **very popular image** that many people use in production.

```bash
docker pull node:18
```

---

## **Step 2 – Look at the Image Size**

```bash
docker images node:18
```

You will see something like:

```
node   18   XXXMB
```

### **Checkpoint 1**

Ask yourself:

* Is this “just Node.js”?
* Why is it so big?

Don’t answer yet - we’ll prove it.

---

## **Step 3 – Look at What’s Inside the Image**

Now inspect how this image was built:

```bash
docker image history node:18
```

You’ll notice:

* many layers
* OS installation steps
* package installs
* setup commands

### **Checkpoint 2**

Answer:

1. Does this look like a full operating system?
2. How many layers do you roughly see?

Important idea:

> Every layer is shipped forever.

---

## **Step 4 – Enter the Container**

Now we go *inside* the image.

```bash
docker run --rm -it node:18 bash
```

If `bash` works, that already tells you something.

Inside the container, run:

```bash
whoami
id
```

### **Checkpoint 3**

Answer:

* Which user are you running as?
* Is it root?

---

## **Step 5 – Discover the Attack Surface**

Still inside the container, run:

```bash
ls /
```

Now check for tools:

```bash
which curl
which wget
which apt
which npm
```

And finally:

```bash
ps aux | head
```

### **Checkpoint 4**

there are **at least 5 things** an attacker could use here:

* shells
* package managers
* network tools
* running processes
* root access

Key realization:

> Attackers don’t install tools — they use what you ship.

Exit the container:

```bash
exit
```

---

## **Step 6 – Compare With a Smaller Image**

Now let’s pull a **minimal image**.

```bash
docker pull node:18-alpine
```

Check its size:

```bash
docker images node:18-alpine
```

### **Checkpoint 5**

Compare:

* `node:18`
* `node:18-alpine`

Which one would you rather defend?

---

## **Step 7 – Enter the Minimal Image**

```bash
docker run --rm -it node:18-alpine sh
```

Inside, try:

```bash
whoami
ls /
which bash
which apt
```

### **Checkpoint 6**

Answer:

1. Is `bash` available?
2. Is `apt` available?
3. Is there *less stuff* overall?

Exit:

```bash
exit
```

---

## **What Just Happened**

You didn’t change your app.

You only changed:

* the **base image**

And suddenly:

* fewer tools
* fewer packages
* smaller image
* smaller attack surface

---

## **Key Takeaways**

* Containers are **not secure by default**
* Popular images ship:

    * full OS
    * shells
    * package managers
    * root user
* Everything inside the image is part of the **attack surface**
* Smaller images = fewer things to exploit
