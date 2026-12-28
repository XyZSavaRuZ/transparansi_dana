class SessionsController < ApplicationController
  def new
    render layout: false
  end

  def create
    user = User.find_by(email: params[:email]&.downcase&.strip)

    if user&.authenticate(params[:password]) && user.admin?
      reset_session

      session[:user_id] = user.id
      session[:auth_version] = user.auth_version
      session[:authenticated_at] = Time.current.to_i

      render json: {
        status: "success",
        message: "Login berhasil.",
        data: {
          user_id: user.id,
          name: user.name,
          role: user.role
        }
      }, status: :ok
    else
      render json: {
        status: "error",
        error: {
          code: "unauthorized",
          message: "Email atau password salah."
        }
      }, status: :unauthorized
    end
  end

  def destroy
    user = current_user
    user&.increment!(:auth_version)

    reset_session

    if request.format.html?
      redirect_to login_path, notice: "Logout berhasil."
    else
      render json: {
        status: "success",
        message: "Logout berhasil."
      }, status: :ok
    end
  end
end
