class DonationRequest < ApplicationRecord
  belongs_to :orphanage
  has_many :donation_request_events, dependent: :destroy

  validates :request_code, presence: true, uniqueness: true
  validates :donor_name, presence: true

  validates :proposed_amount,
            presence: true,
            numericality: { greater_than: 0 }

  validates :status,
            presence: true,
            inclusion: { in: %w[pending confirmed rejected] }
end
