# frozen_string_literal: true

require 'test_helper'

class Web::RepositoriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in(@user)
  end

  test 'should get index' do
    get repositories_path
    assert_response :success
  end

  test 'should get new' do
    get new_repository_path
    assert_response :success
  end

  test 'should create ruby repository' do
    post repositories_path, params: { repository: { github_id: '111' } }

    assert_response :redirect
    assert_redirected_to repositories_path

    perform_enqueued_jobs

    repository = @user.repositories.find_by(github_id: 111)
    assert repository
    assert_equal 'ruby', repository.language
  end

  test 'should create javascript repository' do
    post repositories_path, params: { repository: { github_id: '456' } }

    assert_response :redirect
    assert_redirected_to repositories_path

    perform_enqueued_jobs

    repository = @user.repositories.find_by(github_id: 456)
    assert repository
    assert_equal 'javascript', repository.language
  end

  test 'unsupported languages are filtered at selection stage' do
    github_client = ApplicationContainer[:github_client].new
    service = GithubRepositoryService.new(github_client)
    repos = service.fetch_user_repositories

    assert_not(repos.any? { |r| r.id == 789 })
  end

  test 'should redirect to root if not logged in' do
    delete logout_path

    get repositories_path
    assert_response :redirect
    assert_redirected_to root_path
  end
end
