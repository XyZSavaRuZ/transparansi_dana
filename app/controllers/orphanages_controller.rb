class OrphanagesController < ApplicationController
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
      redirect_to orphanages_path, notice: "Data panti asuhan berhasil ditambahkan."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @orphanage = Orphanage.find(params[:id])
    @orphanage.destroy

    redirect_to orphanages_path, notice: "Data panti asuhan berhasil dihapus."
  end

  private

  def orphanage_params
    params.require(:orphanage).permit(:name, :address, :phone, :email, :description)
  end
end