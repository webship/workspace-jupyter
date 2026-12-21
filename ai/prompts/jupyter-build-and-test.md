Build a JupyterLab notebook server with the notebooks and the test login of its step pack in a sites folder and prove it with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the notebook server named <name> with JupyterLab <4.7.0|X.Y.Z> and the step pack's notebooks in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a server somebody still needs
# a project of type generic (the web container capped at 1 GB): check free -g and df -h / first, build one server at a time
# nothing on the host: the server brings its own Python into its container (uv, in the project folder); only the open-source server, no hosted service, no account anywhere; never print the token or the password
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-jupyter-project.sh <name> --lab-version <4.7.0|X.Y.Z> --install --add-users
   (the step pack's notebooks, the server at the release, its own Python, its test login, running)
2. bash cmd-tools-jupyter-cli.sh <name>
   tell me the releases, the Python, the address and whether it answers
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the login, the address and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the releases, how many scenarios and steps passed.
Then ask me whether to keep the server or remove it with: bash cmd-tools-remove.sh <name>
"""
```
