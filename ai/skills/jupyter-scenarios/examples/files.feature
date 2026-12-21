Feature: The file browser
  As a person who works in notebooks
  I want to find, make, upload and delete files
  So that my notebooks and their data stay in order

  Background:
    Given I am logged in as "user"

  Scenario: Open the data folder and go back
    When I open "data" in the file browser
    Then the file browser should show the folder "data"
    And the file browser should list "sales.csv"
    When I go to the top folder in the file browser
    Then the file browser should list "Welcome.ipynb"

  Scenario: Make a folder and an upload, then delete them
    When I make the folder "reports" in the file browser
    And I upload "notes.txt" in the file browser
    Then the file browser should list "reports"
    And the file browser should list "notes.txt"
    When I delete "notes.txt" in the file browser
    And I delete "reports" in the file browser
    Then the file browser should not list "reports"
    And the file browser should not list "notes.txt"
