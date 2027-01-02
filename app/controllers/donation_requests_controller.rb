class DonationRequestsController < ApplicationController
  before_action :authenticate_user!, only: [
  :index, :create, :show, :update, :destroy
  ]
    def index
    scope = DonationRequest.where(deleted_at: nil)

    unless current_user.admin?
      scope = scope.where(orphanage_id: current_user.orphanage_id)
    end

    if params[:status].present?
      allowed_statuses = %w[pending confirmed rejected]

      unless allowed_statuses.include?(params[:status])
        return render_invalid_query("Filter status tidak valid.")
      end

      scope = scope.where(status: params[:status])
    end

    if params[:donor_name].present?
      unless params[:donor_name].is_a?(String)
        return render_invalid_query("Filter nama donor tidak valid.")
      end

      scope = scope.where(
        "donor_name ILIKE ?",
        "%#{ActiveRecord::Base.sanitize_sql_like(params[:donor_name])}%"
      )
    end

    allowed_sorts = %w[created_at proposed_amount]
    sort = params[:sort].presence || "created_at"
    direction = params[:direction].presence || "desc"

    unless sort.is_a?(String) &&
           direction.is_a?(String) &&
           allowed_sorts.include?(sort) &&
           %w[asc desc].include?(direction)
      return render_invalid_query("Parameter sorting tidak valid.")
    end

    page = (params[:page].presence || "1").to_s
    per_page = (params[:per_page].presence || "10").to_s

    unless page.match?(/\A[1-9]\d*\z/) &&
           per_page.match?(/\A[1-9]\d*\z/)
      return render_invalid_query("Parameter pagination tidak valid.")
    end

    page = page.to_i
    per_page = per_page.to_i

    if per_page > 100
      return render_invalid_query("Maksimum per_page adalah 100.")
    end

    total_items = scope.count
    total_pages = (total_items.to_f / per_page).ceil

    records = scope
      .includes(:orphanage)
      .order(sort => direction, id: :desc)
      .offset((page - 1) * per_page)
      .limit(per_page)

    render json: {
      status: "success",
      data: records.map { |record|
        DonationRequestSerializer.index_data(record)
      },
      pagination: {
        page: page,
        per_page: per_page,
        total_pages: total_pages,
        total_items: total_items
      }
    }, status: :ok
  end

  def create
    Rails.logger.info(
      {
        event: "request_received",
        request_id: request.request_id,
        action: "donation_requests.create"
      }.to_json
    )
    attributes = donation_request_params.to_h

    unless current_user.admin?
      attributes[:orphanage_id] = current_user.orphanage_id
    end

    result = DonationRequestCreator.call(
      attributes,
      request_id: request.request_id
    )

    if result.success?
      render json: DonationRequestSerializer.success(result.donation_request),
             status: :created
    else
      render_error(result)
    end
  end

  def update
  donation_request =
    if current_user.admin?
      DonationRequest.find_by(id: params[:id], deleted_at: nil)
    else
      current_user.orphanage.donation_requests.find_by(id: params[:id], deleted_at: nil)
    end

  unless donation_request
    render json: DonationRequestSerializer.error(
      "not_found",
      "Pengajuan donasi tidak ditemukan."
    ), status: :not_found
    return
  end

  if donation_request.update(donation_request_update_params)
    render json: DonationRequestSerializer.success(donation_request),
           status: :ok
  else
    if donation_request.errors.details[:request_code].any? {
      |error| error[:error] == :taken
    }
      render json: DonationRequestSerializer.error(
        "conflict",
        "Kode pengajuan sudah digunakan."
      ), status: :conflict
    else
      render json: DonationRequestSerializer.error(
        "validation_failed",
        "Pengajuan donasi tidak valid.",
        details: donation_request.errors.to_hash
        ), status: :unprocessable_content
     end
    end
  end

  def show
    donation_request =
      if current_user.admin?
        DonationRequest.find_by(id: params[:id], deleted_at: nil)
      else
        current_user.orphanage.donation_requests.find_by(id: params[:id], deleted_at: nil)
      end

    unless donation_request
      render json: DonationRequestSerializer.error(
        "not_found",
        "Pengajuan donasi tidak ditemukan."
      ), status: :not_found
      return
    end

    render json: DonationRequestSerializer.success(donation_request),
          status: :ok
  end

  def destroy
    unless current_user.admin?
      return render json: DonationRequestSerializer.error(
        "forbidden",
        "Hanya admin yang dapat mengarsipkan pengajuan donasi."
      ), status: :forbidden
    end

    donation_request = DonationRequest.find_by(id: params[:id])

    unless donation_request
      return render json: DonationRequestSerializer.error(
        "not_found",
        "Pengajuan donasi tidak ditemukan."
      ), status: :not_found
    end

    result = RecordArchiver.call(
      record: donation_request,
      actor: current_user,
      reason: params[:reason]
    )

    if result.success?
      return render json: {
        status: "success",
        message: "Pengajuan donasi berhasil diarsipkan."
      }, status: :ok
    end

    error_response = case result.error
    when :reason_required
      ["validation_failed", "Alasan pengarsipan wajib diisi.", :unprocessable_content]
    when :already_archived
      ["conflict", "Pengajuan donasi sudah diarsipkan.", :conflict]
    when :validation_failed
      ["validation_failed", "Pengarsipan gagal karena validasi data.", :unprocessable_content]
    when :internal_error
      ["internal_error", "Terjadi kesalahan saat mengarsipkan pengajuan donasi.", :internal_server_error]
    else
      ["archive_failed", "Pengarsipan pengajuan donasi gagal.", :unprocessable_content]
    end

    render json: DonationRequestSerializer.error(
      error_response[0],
      error_response[1]
    ), status: error_response[2]
  end

  private

  def donation_request_update_params
    params.require(:donation_request).permit(
      :request_code,
      :donor_name,
      :donor_email,
      :proposed_amount
    )
  end

  def donation_request_params
    params.require(:donation_request).permit(
      :orphanage_id,
      :request_code,
      :donor_name,
      :donor_email,
      :proposed_amount
    )
  end

  def render_invalid_query(message)
    render json: DonationRequestSerializer.error(
      "invalid_query",
      message
    ), status: :bad_request
  end

  def render_error(result)
    case result.error
    when :not_found
      render json: DonationRequestSerializer.error(
        "not_found",
        "Panti asuhan tidak ditemukan."
      ), status: :not_found

    when :conflict
      render json: DonationRequestSerializer.error(
        "conflict",
        "Kode pengajuan sudah digunakan."
      ), status: :conflict

    when :validation_failed
      render json: DonationRequestSerializer.error(
        "validation_failed",
        "Pengajuan donasi tidak valid.",
        details: result.donation_request.errors.to_hash
      ), status: :unprocessable_content

    when :internal_error
      render json: DonationRequestSerializer.error(
        "internal_error",
        "Terjadi kesalahan internal. Silakan coba lagi."
      ), status: :internal_server_error
    end
  end
end
