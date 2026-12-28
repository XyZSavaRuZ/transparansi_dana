class DonationRequest < ApplicationRecord
  belongs_to :orphanage
  has_many :donation_request_events, dependent: :restrict_with_error
  has_one :donation, dependent: :restrict_with_error

  PAYMENT_METHODS = %w[
    transfer
    cash
    e_wallet
    other
  ].freeze

  validates :request_code, presence: true, uniqueness: true
  validates :donor_name, presence: true
  validates :donor_email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            allow_blank: true

  validates :proposed_amount,
            presence: true,
            numericality: { greater_than: 0 }

  validates :payment_method,
            inclusion: { in: PAYMENT_METHODS },
            allow_blank: true

  validates :status,
            presence: true,
            inclusion: { in: %w[pending confirmed rejected] }
end
