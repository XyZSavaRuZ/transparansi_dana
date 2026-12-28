class User < ApplicationRecord
  has_secure_password

  belongs_to :orphanage, optional: true

  ROLES = %w[admin staff].freeze

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :role, presence: true, inclusion: { in: ROLES }

  def admin?
    role == "admin"
  end

  def staff?
    role == "staff"
  end
end
