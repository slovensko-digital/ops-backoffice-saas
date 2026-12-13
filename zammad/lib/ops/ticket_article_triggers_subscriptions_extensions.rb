module Ops::TicketArticleTriggersSubscriptionsExtensions
  def trigger_update_subscriptions
    # the Connector's own changes already come from the portal, like the other OPS triggers ignore the tech user
    Ops::ArticleVisibilityChangedWebhookJob.perform_later(self) if saved_change_to_internal? && !User.lookup(id: updated_by_id)&.role?('OPS Tech Account')
    super
  end
end
