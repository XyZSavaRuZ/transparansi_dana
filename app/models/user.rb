class User < ApplicationRecord
  belongs_to :orphanage

  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :password_digest, presence: true
end
