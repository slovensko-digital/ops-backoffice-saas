module Ops::ArticleHiddenByAgent
  FLAG = :ops_hidden_by_agent

  # an article an OPS agent hid in Triage stays hidden; only support (admins) can publish it.
  def self.check!(article, user, internal)
    return unless ActiveModel::Type::Boolean.new.cast(internal) == false
    return unless article.preferences[FLAG]
    return if user.role?('Admin')

    raise Exceptions::Forbidden, __('Tento komentár skryl agent Odkazu pre starostu. Zverejniť ho môže len podpora.')
  end

  # only the Connector (tech account) sets or clears the flag.
  def self.apply!(article, user, value)
    return if value.nil?
    return unless user.role?('OPS Tech Account')

    if ActiveModel::Type::Boolean.new.cast(value)
      article.preferences[FLAG] = true
    else
      article.preferences.delete(FLAG)
    end

    article.save!
  end
end
