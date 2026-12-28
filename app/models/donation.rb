class Donation < ApplicationRecord
  belongs_to :orphanage
  belongs_to :donation_request, optional: true

  validates :donation_code, presence: true, uniqueness: true
  validates :donor_name, presence: true
  validates :donor_email,
            format: { with: URI::MailTo::EMAIL_REGEXP },
            allow_blank: true
  validates :amount,
            presence: true,
            numericality: { greater_than: 0 }
  validates :donation_date, presence: true
  validates :payment_method,
            presence: true,
            inclusion: { in: DonationRequest::PAYMENT_METHODS }
end
