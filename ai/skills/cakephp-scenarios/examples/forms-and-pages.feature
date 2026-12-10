Feature: Forms the app refuses, and its own pages
  As the owner of the app
  I want the app to refuse what it must, from its own forms and from elsewhere, and to show no debug information
  So that no account is made by mistake, no other site acts for an account, and a visitor never sees how the app is built

  # The form that adds an account is tested through its refusals only: the address is one the app already has.

  Scenario: A taken address is refused
    Given I am an anonymous user
    When I go to "/users/add"
    And I fill in "Email" with "user@example.com"
    And I fill in "Password" with "Not-saved-by-the-suite-1"
    And I press "Submit"
    Then I should see the error message "The user could not be saved. Please, try again."
    And the "Email" field should have the error "The provided value is invalid"

  @js-off
  Scenario: A form sent with a forged token is refused, and nothing is saved
    Given I am a logged in user with the "administrator" user
    And I am on "/articles/add"
    When I fill in "Title" with "An article that must never be saved"
    And I fill in "Slug" with "an-article-that-must-never-be-saved"
    And I press "Submit" with a forged token
    Then I should see the 403 error page
    When I go to "/articles"
    Then the list should count 25 records

  @js-off
  Scenario: A login form sent from another site does not log anybody in
    Given I am an anonymous user
    When a page of another site sends the login form of "user" to "/users/login"
    Then I should see the 403 error page
    And I should not be logged in

  @js-off
  Scenario: An error nothing catches answers the plain 500 page (the app built with --test-pages --production)
    Given I am an anonymous user
    When I go to "/test-fixtures/server-error"
    Then I should see the 500 error page
    And the page should not show debug information
    And I should not see the debug toolbar

  @development
  Scenario: The debug toolbar shows what the app did for the page (the app in development)
    Given I am an anonymous user
    When I go to "/articles"
    Then I should see the debug toolbar
    When I open the "Sql Log" panel of the debug toolbar
    Then the "Sql Log" panel of the debug toolbar should show "Total Queries"
