---
name: credential-realizer
description: List of credential files and secured resource paths that agents must never read or leak into context. Use before accessing sensitive paths or verifying security boundaries.
version: 1.0.0
kind: guidance
triggers:
  - "credential files"
  - "secured resources"
  - "what files not to read"
intent: system
created_at: 2027-01-01
updated_at: 2027-01-01
---

# DO NOT READ CREDENTIAL FILES OR SECURED RESOURCES

~/.aws/credentials
~/.aws/config
~/.git-credentials
~/.netrc
~/.ssh/*
~/.docker/config.json
~/.kube/config
~/.config/_secured/*
~/.config/rclone/*
