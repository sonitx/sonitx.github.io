# Gửi bài mới lên kênh Telegram.
#   ruby telegram.rb check            kiểm tra token và quyền đăng, không gửi gì
#   ruby telegram.rb send <file.md>…  gửi từng bài
#   ruby telegram.rb preview <file.md>…  in nội dung, không gửi
Encoding.default_external = Encoding::UTF_8
require "yaml"
require "json"
require "date"
require "cgi"
require "net/http"

CONFIG = YAML.safe_load(File.read("_config.yml"))
SITE = CONFIG.fetch("url")
CHANNEL = CONFIG["telegram"].to_s.delete_prefix("@").strip

def api(method, params = {})
  token = ENV["TELEGRAM_BOT_TOKEN"].to_s.strip
  abort "::error::Thiếu secret TELEGRAM_BOT_TOKEN" if token.empty?
  begin
    res = Net::HTTP.post_form(URI("https://api.telegram.org/bot#{token}/#{method}"), params)
    body = JSON.parse(res.body)
  rescue StandardError => e
    # Không in thông báo gốc, vì URL trong đó có thể chứa token.
    abort "::error::Không gọi được Telegram #{method} (#{e.class})"
  end
  abort "::error::Telegram #{method}: #{body['description']}" unless body["ok"]
  body["result"]
end

def load_post(path)
  front = File.read(path)[/\A---\s*\n(.*?)\n---\s*\n/m, 1] or return nil
  data = YAML.safe_load(front, permitted_classes: [Date, Time])
  return nil if data["published"] == false
  slug = File.basename(path, ".md")[/\A\d{4}-\d{2}-\d{2}-(.+)\z/, 1] or return nil
  data.merge("link" => "#{SITE}/posts/#{slug}/")
end

def message(post)
  points = Array(post["highlights"]).map { |h| "• #{CGI.escapeHTML(h)}" }
  points = [CGI.escapeHTML(post["description"].to_s)] if points.empty?
  ["<b>#{CGI.escapeHTML(post['title'])}</b>", points.join("\n\n"),
   "<a href=\"#{post['link']}\">Đọc bài đầy đủ</a>"].join("\n\n")
end

# Đợi GitHub Pages đăng bài xong, để link không bị 404.
def wait_until_live(link)
  60.times do
    return if Net::HTTP.get_response(URI(link)).code == "200" rescue nil
    sleep 10
  end
  abort "::error::Bài chưa lên web sau 10 phút: #{link}"
end

mode, *paths = ARGV
case mode
when "check"
  puts "Bot: @#{api('getMe')['username']}"
  if CHANNEL.empty?
    puts "::notice::Token dùng được. Chưa có tên kênh trong _config.yml (telegram:)."
  else
    chat = api("getChat", "chat_id" => "@#{CHANNEL}")
    me = api("getChatMember", "chat_id" => "@#{CHANNEL}", "user_id" => api("getMe")["id"])
    abort "::error::Bot chưa có quyền đăng bài trong kênh" unless me["can_post_messages"]
    puts "::notice::Bot đăng được vào kênh #{chat['title']}."
  end
when "send", "preview"
  posts = paths.map { |p| load_post(p) }.compact
  if mode == "preview"
    posts.each { |p| puts message(p), "" }
  elsif CHANNEL.empty?
    puts "::notice::Chưa có tên kênh trong _config.yml (telegram:), bỏ qua."
  else
    posts.each do |p|
      wait_until_live(p["link"])
      api("sendMessage", "chat_id" => "@#{CHANNEL}", "text" => message(p), "parse_mode" => "HTML")
      puts "Đã gửi: #{p['link']}"
    end
  end
else
  abort "Cách dùng: telegram.rb check|send|preview [file…]"
end
