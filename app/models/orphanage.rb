class Orphanage < ApplicationRecord
  has_many :users, dependent: :restrict_with_error
  has_many :donation_requests, dependent: :restrict_with_error
  has_many :donations, dependent: :restrict_with_error

  validates :name, presence: true
  validates :address, presence: true
end
