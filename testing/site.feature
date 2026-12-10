Feature: The app answers and its accounts work
  As the owner of the app
  I want the login page, the list of articles and each default account to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The app is the CMS tutorial (cmd-cakephp-project.sh <name> --install --cms --add-users); the accounts are the
  # default ones (cmd-tools-cakephp-cli.sh --add-users). A scenario logs in by a handle of the users registry in
  # cucumber.js, so no password is written here.

  @critical
  Scenario: The login page is served with its form
    Given I am an anonymous user
    When I go to "/users/login"
    Then the response status code should be 200
    And I should see the login form
    And I should not see any error message

  @critical
  Scenario: A visitor reads the list of articles
    Given I am an anonymous user
    When I go to "/articles"
    Then the response status code should be 200
    And I should see "Articles"
    And I should not see the login form

  Scenario: A page that needs an account sends a visitor to the login form
    Given I am an anonymous user
    When I go to "/articles/add"
    Then I should see the login form
    And the login form should send me back to "/articles/add"

  Scenario Outline: The <account> account logs in and out
    Given I am a logged in user with the "<account>" user
    Then I should be logged in
    When I log out
    Then I should see the login form
    And I should not be logged in

    Examples:
      | account       |
      | administrator |
      | user          |

  Scenario: A wrong password is refused
    Given I am an anonymous user
    When I log in with the email "user@example.com" and the password "not-the-password"
    Then I should see the error message "Invalid username or password"
    And I should not be logged in

  @js-off
  Scenario: An address the app does not have answers 404
    Given I am an anonymous user
    When I go to "/no-such-page-of-the-app"
    Then the response status code should be 404
