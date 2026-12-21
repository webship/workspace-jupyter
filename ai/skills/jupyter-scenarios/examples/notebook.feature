Feature: A notebook runs and shows its outputs
  As a person who works in notebooks
  I want the cells of a notebook to run in order and show their outputs and errors
  So that a broken notebook is caught before anybody reads it

  Background:
    Given I am logged in as "user"

  Scenario: Run the welcome notebook
    When I open "Welcome.ipynb" in the file browser
    Then the notebook should have 4 cells
    And cell 1 should show the text "Tea shop notebook"
    When I run all cells
    Then cell 2 should show the output "3 products"
    And cell 3 should show the output "Total: 9"
    When I close the "Welcome.ipynb" tab without saving
    Then the "Welcome.ipynb" tab should not be open

  Scenario: A cell that fails stops the run
    When I open "Errors.ipynb" in the file browser
    And I run all cells
    Then cell 3 should show the error "ZeroDivisionError"
    And cell 4 should not have run
    When I close the "Errors.ipynb" tab without saving
    Then the server should run 0 kernels
