
class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  SESSION_TTL = 30.minutes

  helper_method :current_user

  private

  def current_user
    return @current_user if defined?(@current_user)

    user = User.find_by(id: session[:user_id])

    authenticated_at = session[:authenticated_at]
    session_version = session[:auth_version]
    now = Time.current.to_i

    valid_timestamp =
      authenticated_at.is_a?(Integer) &&
      authenticated_at <= now &&
      (now - authenticated_at) <= SESSION_TTL.to_i

    valid_session =
     user.present? &&
     user.admin? &&
     session_version == user.auth_version &&
     valid_timestamp

    unless valid_session
      reset_session if session[:user_id].present?
      @current_user = nil
      return @current_user
    end

    @current_user = user
  end

  def authenticate_user!
    return if current_user

    if request.format.html?
      redirect_to login_path
    else
      render json: {
        status: "error",
        error: {
          code: "unauthorized",
          message: "Silakan login terlebih dahulu."
        }
      }, status: :unauthorized
    end
  end
end
