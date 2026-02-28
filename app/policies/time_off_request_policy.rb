class TimeOffRequestPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    same_company? && (user.admin? || record.user_id == user.id || record.user.manager_id == user.id)
  end

  def create?
    true
  end

  def update?
    same_company? && record.user_id == user.id && (record.pending? || record.denied?)
  end

  def edit?
    update?
  end

  def destroy?
    same_company? && record.user_id == user.id && record.pending?
  end

  def approve?
    same_company? && manager_or_admin? && record.pending?
  end

  def deny?
    same_company? && manager_or_admin? && record.pending?
  end

  relation_scope do |relation|
    company_records = relation.joins(:user).where(users: { company_id: user.company_id })

    if user.admin?
      company_records
    elsif user.manager?
      company_records.where(users: { id: user.id }).or(company_records.where(users: { manager_id: user.id }))
    else
      company_records.where(users: { id: user.id })
    end
  end

  private

  def same_company?
    record.user.company_id == user.company_id
  end

  def manager_or_admin?
    user.admin? || record.user.manager_id == user.id
  end
end
