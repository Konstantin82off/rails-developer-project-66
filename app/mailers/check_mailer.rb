# frozen_string_literal: true

class CheckMailer < ApplicationMailer
  def failure_report(check_id)
    @check = Repository::Check.find(check_id)
    @repository = @check.repository
    @user = @repository.user

    mail(
      to: @user.email,
      subject: "Check failed for #{@repository.full_name}"
    )
  end

  def success_report(check_id)
    @check = Repository::Check.find(check_id)
    @repository = @check.repository
    @user = @repository.user

    mail(
      to: @user.email,
      subject: "Check passed for #{@repository.full_name}"
    )
  end

  def execution_error_report(check_id)
    @check = Repository::Check.find(check_id)
    @repository = @check.repository
    @user = @repository.user

    mail(
      to: @user.email,
      subject: "Execution error for #{@repository.full_name}"
    )
  end
end
