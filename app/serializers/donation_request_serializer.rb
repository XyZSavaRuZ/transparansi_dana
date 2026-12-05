class DonationRequestSerializer
  def self.success(donation_request)
    {
      status: "success",
      data: {
        id: donation_request.id,
        request_code: donation_request.request_code,
        donor_name: donation_request.donor_name,
        proposed_amount: donation_request.proposed_amount,
        status: donation_request.status
      }
    }
  end

  def self.index_data(donation_request)
    success(donation_request)[:data].merge(
      orphanage_name: donation_request.orphanage.name
    )
  end

  def self.error(code, message, details: nil)
    error = {
      code: code,
      message: message
    }

    error[:details] = details if details

    {
      status: "error",
      error: error
    }
  end
end
