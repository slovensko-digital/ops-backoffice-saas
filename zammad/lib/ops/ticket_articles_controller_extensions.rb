module Ops::TicketArticlesControllerExtensions
  def update
    # old desktop update article visibility
    article = Ticket::Article.find(params[:id])

    Ops::ArticleVisibilityWindow.check!(article, current_user)
    Ops::ArticleHiddenByAgent.check!(article, current_user, params[:internal])

    Service::Ticket::Update::Validator::OpsEnsureRoleForArticleVisibilityChange.new(
      ticket: article.ticket,
      article_data: { internal: params[:internal] },
      user: current_user,
    ).valid!

    # the flag and the visibility change land together, or neither does
    ActiveRecord::Base.transaction do
      Ops::ArticleHiddenByAgent.apply!(article, current_user, params[:ops_hidden_by_agent])

      super
    end
  end
end
