class OrphanagesController < ApplicationController
  layout "public_directory", only: [:index, :show]

  before_action :require_admin!, only: [:new, :create]

  def index
    @orphanages = Orphanage.where(deleted_at: nil)
  end

  def show
    @orphanage = Orphanage.find_by!(id: params[:id], deleted_at: nil)
  end

  def new
    @orphanage = Orphanage.new
  end

  def create
    @orphanage = Orphanage.new(orphanage_params)

    if @orphanage.save
      redirect_to orphanages_path,
                  notice: "Data panti asuhan berhasil ditambahkan."
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def require_admin!
    return if current_user&.admin?

    if current_user
      render json: {
        status: "error",
        error: {
          code: "forbidden",
          message: "Anda tidak memiliki izin untuk melakukan tindakan ini."
        }
      }, status: :forbidden
    else
      authenticate_user!
    end
  end

  def orphanage_params
    params.require(:orphanage).permit(
      :name,
      :address,
      :phone,
      :email,
      :description
    )
  end
end
