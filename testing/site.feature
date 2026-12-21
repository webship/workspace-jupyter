Feature: The notebook server answers, logs in and runs a notebook
  As the owner of the notebook server
  I want its login, its file browser and a run of a notebook to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # It passes on a server built with --install --add-users (the notebooks of the step pack and the test login); for
  # your own notebooks, change the names, cells and outputs.

  @critical
  Scenario: The server logs in and lists the notebooks
    Given I am logged in as "user"
    Then I should be logged in
    And the file browser should list "Welcome.ipynb"
    And the file browser should list "data"

  Scenario: A notebook runs and shows its outputs
    Given I am logged in as "user"
    When I open "Welcome.ipynb" in the file browser
    And I run all cells
    Then cell 2 should show the output "3 products"
    And cell 3 should show the output "Total: 9"
    When I close the "Welcome.ipynb" tab without saving
    Then the "Welcome.ipynb" tab should not be open

  Scenario: A wrong password is refused
    When I try to log in with the password "not-the-password"
    Then the login should be refused with "Invalid credentials"
    And I should not be logged in
