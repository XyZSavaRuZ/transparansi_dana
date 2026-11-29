class DonationRequestEvent < ApplicationRecord
  belongs_to :donation_request

  validates :event_type, presence: true
end
