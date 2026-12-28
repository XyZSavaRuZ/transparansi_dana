class DonationSerializer
  def self.success(donation)
    {
      status: "success",
      data: {
        id: donation.id,
        donation_code: donation.donation_code,
        donor_name: donation.donor_name,
        donor_email: donation.donor_email,
        amount: donation.amount,
        donation_date: donation.donation_date,
        payment_method: donation.payment_method,
        description: donation.description,
        orphanage_id: donation.orphanage_id
      }
    }
  end

  def self.index_data(donation)
    success(donation)[:data].merge(
      orphanage_name: donation.orphanage.name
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
