class DonationsController < ApplicationController
  before_action :authenticate_user!

  def index
    scope = Donation.all

    unless current_user.admin?
      scope = scope.where(orphanage_id: current_user.orphanage_id)
    end

    if params[:donor_name].present?
      unless params[:donor_name].is_a?(String)
        return render_invalid_query("Filter nama donatur tidak valid.")
      end

      scope = scope.where(
        "donor_name ILIKE ?",
        "%#{ActiveRecord::Base.sanitize_sql_like(params[:donor_name])}%"
      )
    end

    allowed_sorts = %w[created_at donation_date amount]
    sort = params[:sort].presence || "donation_date"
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
        DonationSerializer.index_data(record)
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
    attributes = donation_params

    if current_user.admin?
      orphanage = Orphanage.find_by(id: attributes[:orphanage_id])

      unless orphanage
        return render json: DonationSerializer.error(
          "not_found",
          "Panti asuhan tidak ditemukan."
        ), status: :not_found
      end

      donation = orphanage.donations.new(
        attributes.except(:orphanage_id)
      )
    else
      donation = current_user.orphanage.donations.new(
        attributes.except(:orphanage_id)
      )
    end

    if donation.save
      render json: DonationSerializer.success(donation),
             status: :created
    else
      render json: DonationSerializer.error(
        "validation_failed",
        "Data donasi tidak valid.",
        details: donation.errors.to_hash
      ), status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    render json: DonationSerializer.error(
      "conflict",
      "Kode donasi sudah digunakan."
    ), status: :conflict
  end

  def show
    donation = accessible_donations.find_by(id: params[:id])

    unless donation
      return render json: DonationSerializer.error(
        "not_found",
        "Data donasi tidak ditemukan."
      ), status: :not_found
    end

    render json: DonationSerializer.success(donation), status: :ok
  end

  def update
    unless current_user.admin?
      return render json: DonationSerializer.error(
        "forbidden",
        "Staff tidak memiliki izin untuk mengubah data donasi."
      ), status: :forbidden
    end

    donation = Donation.find_by(id: params[:id])

    unless donation
      return render json: DonationSerializer.error(
        "not_found",
        "Data donasi tidak ditemukan."
      ), status: :not_found
    end

    if donation.update(donation_update_params)
      render json: DonationSerializer.success(donation), status: :ok
    else
      render json: DonationSerializer.error(
        "validation_failed",
        "Data donasi tidak valid.",
        details: donation.errors.to_hash
      ), status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    render json: DonationSerializer.error(
      "conflict",
      "Kode donasi sudah digunakan."
    ), status: :conflict
  end

  def destroy
    unless current_user.admin?
      return render json: DonationSerializer.error(
        "forbidden",
        "Staff tidak memiliki izin untuk menghapus data donasi."
      ), status: :forbidden
    end

    donation = Donation.find_by(id: params[:id])

    unless donation
      return render json: DonationSerializer.error(
        "not_found",
        "Data donasi tidak ditemukan."
      ), status: :not_found
    end

    donation.destroy!

    render json: {
      status: "success",
      message: "Data donasi berhasil dihapus."
    }, status: :ok
  end

  private

  def accessible_donations
    if current_user.admin?
      Donation.all
    else
      current_user.orphanage.donations
    end
  end

  def donation_params
    params.require(:donation).permit(
      :orphanage_id,
      :donation_code,
      :donor_name,
      :donor_email,
      :amount,
      :donation_date,
      :payment_method,
      :description
    )
  end

  def donation_update_params
    params.require(:donation).permit(
      :donation_code,
      :donor_name,
      :donor_email,
      :amount,
      :donation_date,
      :payment_method,
      :description
    )
  end

  def render_invalid_query(message)
    render json: DonationSerializer.error(
      "invalid_query",
      message
    ), status: :bad_request
  end
end