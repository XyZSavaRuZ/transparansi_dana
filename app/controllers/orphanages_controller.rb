class OrphanagesController < ApplicationController
  layout "public_directory", only: [:index, :show]

  before_action :require_admin!, only: [:new, :create, :destroy]

  def index
    @orphanages = Orphanage.all
  end

  def show
    @orphanage = Orphanage.find(params[:id])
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

  def destroy
    @orphanage = Orphanage.find(params[:id])

    if @orphanage.destroy
      redirect_to orphanages_path,
                  notice: "Data panti asuhan berhasil dihapus."
    else
      redirect_to orphanages_path,
                  alert: "Data panti asuhan tidak dapat dihapus."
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
