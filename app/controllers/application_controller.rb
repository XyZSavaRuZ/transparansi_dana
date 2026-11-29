
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  helper_method :current_user

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = User.find_by(id: session[:user_id])
  end

  def authenticate_user!
    return if current_user

    render json: {
      status: "error",
      error: {
        code: "unauthorized",
        message: "Silakan login terlebih dahulu."
      }
    }, status: :unauthorized
  end
end
