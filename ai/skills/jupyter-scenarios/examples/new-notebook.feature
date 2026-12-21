Feature: A new notebook
  As a person who works in notebooks
  I want to start a notebook from the launcher, run it and save it under a name
  So that new work starts from a clean page

  Scenario: Start, run, save, then delete a new notebook
    Given I am logged in as "user"
    When I start "Python 3 (ipykernel)" from the "Notebook" section of the launcher
    Then the notebook should have 1 cell
    When I write "print('fresh')" in cell 1
    And I run cell 1
    Then cell 1 should show the output "fresh"
    When I save the notebook as "Scratch.ipynb"
    Then the "Scratch.ipynb" tab should not have unsaved changes
    When I close the "Scratch.ipynb" tab
    And I delete "Scratch.ipynb" in the file browser
    Then the file browser should not list "Scratch.ipynb"
