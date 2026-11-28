class DonationRequestCreator
  Result = Struct.new(:donation_request, :error, keyword_init: true) do
    def success?
      error.nil?
    end
  end

  def self.call(params)
    new(params).call
  end

  def initialize(params)
    @params = params
  end

  def call
    orphanage = Orphanage.find_by(id: @params[:orphanage_id])

    return failure(:not_found) unless orphanage

    if DonationRequest.exists?(request_code: @params[:request_code])
      return failure(:conflict)
    end

    donation_request = orphanage.donation_requests.new(
      @params.except(:orphanage_id)
    )

    if donation_request.save
      Result.new(donation_request: donation_request, error: nil)
    else
      Result.new(donation_request: donation_request, error: :validation_failed)
    end
  rescue ActiveRecord::RecordNotUnique
    failure(:conflict)
  end

  private

  def failure(error)
    Result.new(donation_request: nil, error: error)
  end
end