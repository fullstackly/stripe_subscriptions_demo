module Api
  class AuthenticationController < ApplicationController
    skip_before_action :verify_authenticity_token

    # POST /login
    # Params: { username: <email>, password: <password> }
    # Behavior: no tokens, no server-side session. Returns 200 on success, 401 on failure.
    def login
      username = params[:username].presence || params[:email].presence
      password = params[:password]

      unless username && password
        head :bad_request
        return
      end

      user = User.find_by(email: username)

      if user&.valid_password?(password)
        render json: { user_id: user.id }, status: :ok
      else
        head :unauthorized
      end
    end
  end
end
