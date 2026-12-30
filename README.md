# Alderbuck device setup

Connects a Windows 11 Pro laptop to an alderbuck.com account.

1. Right-click the **Start** button and choose **Terminal (Admin)**. When Windows asks for permission, choose **Yes**.
2. Paste this line and press Enter:

```
irm https://alderbuck.github.io/device-setup/join.ps1 | iex
```

The script opens the Microsoft sign-in for joining the PC, waits for the join to finish, then turns off automatic sign-in. It never asks for, reads or stores a password.

For Alderbuck Energy staff. Run it only when the IT Administrator has asked you to.
