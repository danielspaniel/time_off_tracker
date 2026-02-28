class ApplicationController < ActionController::Base
  include Pagy::Backend

  allow_browser versions: :modern
  stale_when_importmap_changes

  before_action :authenticate_user!
  before_action :set_paper_trail_whodunnit

  rescue_from ActionPolicy::Unauthorized do |ex|
    redirect_to root_path, alert: "You are not authorized to perform this action."
  end
end
