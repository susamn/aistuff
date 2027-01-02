---
name: house-rules
description: Personal machine setup, Python virtualenv workflow, PR discipline, and dotfiles conventions. Use when starting work on this machine or checking personal workflow rules.
version: 1.0.0
kind: guidance
triggers:
  - "house rules"
  - "how is my machine set up"
  - "my workflow conventions"
intent: system
created_at: 2027-01-01
updated_at: 2027-01-01
---

# House Rules

* Use `pyenv` to manage Python virtual environments. Avoid using `pip install --user` or `sudo pip install`.
* Use `pyenv activate playground` to activate the virtual environment in where you want to run your code. Use `pyenv deactivate` to exit the virtual environment.
* Smaller PRs are better. Each PR should be self-contained and address a single concern. Avoid bundling unrelated changes together.
* I manage dotfiles in github and place in the home folder. I also use a lot of aliases to make my workflow more efficient. You can find my dotfiles [here](~/dotfiles).

