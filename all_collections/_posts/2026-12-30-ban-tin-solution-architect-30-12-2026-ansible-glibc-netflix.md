---
layout: post
title: "Bản Tin Solution Architect ngày 30/12/2026: Ansible Galaxy bị xâm nhập, lỗi glibc, Netflix"
date: 2026-12-30 08:00:00 +0700
categories: ["Kiến trúc hệ thống", "Hiệu năng", "AI system"]
description: "Bản tin Solution Architect 30/12: Ansible Galaxy bị xâm nhập, lỗi glibc cho chiếm root, Netflix rút pipeline ML từ 9 giờ còn 1 giờ, Grab chặn lỗi dây chuyền."
highlights:
  - "Nếu từng đăng nhập Ansible Galaxy bằng GitHub, hãy thu hồi quyền OAuth và đối chiếu mọi collection tải về từ ngày 7/12."
  - "Trước khi tối ưu một pipeline, hãy tách thời gian chờ khỏi thời gian tính toán, vì phần chậm nhất có thể không nằm ở code."
  - "Đường dự phòng từ cache về database phải có giới hạn, nếu không chính nó sẽ làm database quá tải khi cache gặp sự cố."
telegram:
  hook: "Hôm nay: kho Ansible chính thức bị xâm nhập, lỗi Linux 26 năm tuổi cho chiếm quyền root, và cách Netflix chạy ML nhanh gấp 9 lần."
  items:
    - icon: "🚨"
      title: "Kho Ansible Galaxy bị xâm nhập và phải ngừng hoạt động"
      text: "Kẻ tấn công chạy được mã trên máy chủ của kho chia sẻ mã tự động hoá này và nhắm vào token GitHub của người dùng. Chưa rõ có gói nào bị sửa hay không."
      tip: "Thu hồi quyền của Ansible Galaxy trong GitHub và rà các gói tải từ ngày 7/12."
    - icon: "🔓"
      title: "Lỗi 26 năm tuổi trong glibc cho người dùng thường chiếm quyền root"
      text: "glibc là thư viện nền của hầu hết bản Linux. Người đã có tài khoản trên máy có thể lợi dụng một biến môi trường để lên quyền cao nhất. Ubuntu và Debian đã có bản vá."
      tip: "Cập nhật máy dùng chung và máy build trước, rồi khởi động lại."
    - icon: "🎬"
      title: "Netflix xử lý một tập phim từ 9 giờ còn 1 giờ"
      text: "Phần lớn thời gian cũ là chờ khởi động và xếp hàng, không phải chạy mô hình. Netflix lưu lại kết quả đã tính và gộp các yêu cầu trùng nhau."
      tip: "Đo riêng thời gian chờ và thời gian chạy trước khi mua thêm GPU."
  more:
    - "🛡️ Grab ngăn sự cố cache kéo sập database"
    - "🤖 AI agent báo xong việc, nhưng 76% số lượt đó dưới nửa điểm khi hệ thống chạy tiếp"
    - "⭐ 5 repo GitHub đáng chú ý"
---

Điểm chung của năm bài hôm nay là **rủi ro thường nằm ở phần ít ai nhìn tới.** Ở Ansible Galaxy, đó là bước đọc tài liệu của một gói vừa tải lên, nơi mã lạ được chạy ngay trên máy chủ. Trong glibc, đó là một biến môi trường bị bỏ sót từ năm 1999. Netflix phát hiện pipeline machine learning của mình chậm chủ yếu vì chờ đợi, thứ mà dashboard cũ không đo. Grab nhận ra đường dự phòng về database lại là đường lan truyền sự cố. Còn với AI agent, khoảng trống nằm giữa câu "đã xong" và trạng thái thật của hệ thống sau vài lần khởi động lại. Cuối bài là 5 repo GitHub đáng chú ý trong tuần.

## 1. Ansible Galaxy bị xâm nhập, chưa rõ có collection nào bị sửa

Ansible Galaxy, kho collection công khai của Ansible, đã ngừng hoạt động từ 26/12. Theo [The Hacker News](https://thehackernews.com/2026/12/hackers-breached-ansible-galaxy-and.html) (29/12), từ ngày 7/12 kẻ tấn công tải lên các collection chứa mã độc. Máy chủ chạy `ansible-doc` trên gói mới nên nạp luôn mã Python bên trong. Mã này nhắm vào khoá đám mây và token GitHub của người dùng. Đội Ansible xác nhận sự cố, đã đổi thông tin xác thực và huỷ các phiên đăng nhập. Red Hat chưa công bố nguyên nhân gốc. [Theo BleepingComputer](https://www.bleepingcomputer.com/news/security/red-hat-takes-ansible-galaxy-offline-following-security-breach/), hãng bảo mật Lava nói log làm lộ 62 token GitHub; con số này chưa được Red Hat xác nhận.

**Lời khuyên cho architect:** Hãy thu hồi quyền OAuth của Ansible Galaxy trong GitHub và đổi token dùng để phát hành. Sau đó, liệt kê mọi collection đã tải từ 7/12, kể cả qua CI và kho nội bộ, rồi đối chiếu với git tag. Đừng xoá cache, vì đó có thể là bằng chứng duy nhất. Ghim phiên bản là chưa đủ khi chính kho có thể bị sửa; cần ghim cả checksum và dùng bản sao nội bộ đã duyệt. Đổi lại, bạn nhận bản vá chậm hơn. Nếu tự vận hành galaxy_ng, hãy tắt `run_ansible_doc`. Bài học thiết kế: mọi bước xử lý nội dung người lạ tải lên phải chạy trong sandbox không có bí mật.

## 2. Lỗi glibc tồn tại 26 năm cho phép người dùng thường lên root

[Wakefield công bố phân tích CVE-2026-136270](https://wakefield.co/research/glibc-local-privilege-escalation) (cập nhật 29/12), lỗi leo thang đặc quyền trong glibc. Biến môi trường `OUTPUT_CHARSET` không bị loại bỏ khi chạy chương trình setuid như `su`. Người dùng cục bộ có thể làm hỏng một thông báo lỗi đã dịch, rồi biến nó thành cách ghi vào bộ nhớ của tiến trình root. Bản vá có từ 8/12. Cách khai thác cần máy cài ít nhất một gói ngôn ngữ, nên nhiều máy chủ Ubuntu tối giản và phần lớn container không dính. Tuy vậy, nhóm cho biết image `postgres` chính thức bị ảnh hưởng trong thử nghiệm của họ. Alpine không bị ảnh hưởng vì dùng musl.

**Lời khuyên cho architect:** Lỗi này không khai thác được từ xa, nhưng rất hữu ích cho kẻ tấn công đã chạy được mã với quyền thấp. Hãy vá trước máy dùng chung và runner CI. [LinuxSecurity liệt kê phiên bản đã vá](https://linuxsecurity.com/features/glibc-vulnerability-ubuntu-debian-privilege-escalation) cho Ubuntu và Debian; hãy so phiên bản gói đầy đủ, vì bản phân phối vá ngược mà không đổi số phiên bản gốc. Tiến trình đang chạy vẫn dùng thư viện cũ, nên cần khởi động lại. Với container, hãy build lại image, chạy bằng người dùng thường và bật `no-new-privileges` để vô hiệu hoá setuid. Đánh đổi là một số công cụ cần `sudo` hoặc `su` sẽ ngừng hoạt động.

## 3. Netflix rút pipeline machine learning từ 9 giờ còn 1 giờ

[Netflix kể lại việc xây lại nền tảng](https://netflixtechblog.com/from-nine-hours-to-one-rethinking-how-netflix-runs-machine-learning-on-its-catalog-3c697eeed4e4) (28/12) chạy mô hình trên kho phim. Trước đây, một tập dài 45-60 phút mất trung vị khoảng 9 giờ 10 phút, nhưng chỉ khoảng 39% là tính toán. Phần còn lại là chờ khởi động, xếp lịch và làm lại việc cũ. Hệ thống mới lưu kết quả theo tên luồng, mã nội dung và phiên bản code; yêu cầu trùng trong một mùa phim được gộp lại; bước tiền xử lý được đưa vào cùng tiến trình với mô hình trên GPU. Theo số liệu Netflix tự công bố, trung vị còn khoảng 1 giờ, còn p95 giảm từ gần 25 giờ xuống 1 giờ 18 phút.

**Lời khuyên cho architect:** Hãy gắn một mã định danh xuyên suốt yêu cầu, rồi đo thời gian chờ và thời gian chạy của từng bước. Nếu phần chờ chiếm đa số, đổi mô hình hay mua thêm GPU sẽ không giúp nhiều. Cache nên được kiểm tra bằng một bước CPU rẻ, trước khi xin GPU. Khoá cache phải có phiên bản code, và chính sách xoá dữ liệu phải khớp với cache để tránh trỏ vào kết quả đã mất. Gộp yêu cầu tiết kiệm nhiều nhưng khiến một số kết quả về muộn, và bên gọi phải xử lý được trạng thái huỷ. Với vài job mỗi ngày, chỉ cần đo đạc và cache, chưa cần nền tảng riêng.

## 4. Grab giới hạn đường dự phòng để sự cố cache không kéo sập database

Bài gốc của [Grab](https://engineering.grab.com/shared-merchant-data-service) đăng ngày 18/11, được [InfoQ giới thiệu lại](https://www.infoq.com/news/2026/12/grab-merchant-data-resilience/) hôm 28/12. Dịch vụ dữ liệu cửa hàng của họ đọc Redis trước, không có thì hỏi database. Khi cache gặp sự cố, các lượt đọc dồn về database, việc thử lại làm tải tăng thêm và hệ thống hồi phục rất chậm. Grab chia yêu cầu thành ba mức ưu tiên dựa trên danh tính đã xác thực. Mỗi truy vấn dự phòng phải xin token từ một ngân sách chung, hết thì bị từ chối ngay. Việc nền không được dùng đường dự phòng khi cache lỗi. Grab nói CPU database thấp hơn khi thử tải nặng, nhưng không công bố con số.

**Lời khuyên cho architect:** Hãy tìm mọi chỗ "cache lỗi thì đọc database" và hỏi database chịu được bao nhiêu tải. Tách hai trường hợp: không có dữ liệu trong cache là bình thường, còn cache hết thời gian chờ là sự cố và cần giới hạn. Bước đầu đơn giản là đặt trần số truy vấn dự phòng chạy cùng lúc và giới hạn số lần thử lại. Chia mức ưu tiên và ngân sách chung chỉ đáng làm khi nhiều đội cùng dùng một dịch vụ. Đánh đổi là chấp nhận từ chối một phần yêu cầu để giữ phần còn lại, nên cần thống nhất trước với bên nghiệp vụ về dữ liệu nào được phép cũ và cũ bao lâu.

## 5. AI agent báo đã xong, nhưng hệ thống chạy tiếp thì hỏng

[Production Engineering Benchmark](https://arxiv.org/abs/2612.37838) (bản thảo arXiv, 22/12) đo AI agent bằng 41 việc vận hành trên hệ thống đang chạy, từ hạ tầng, dữ liệu đến SRE. Mỗi việc bắt đầu bằng một ticket thiếu thông tin quan trọng. Bộ chấm cho hệ thống chạy tiếp qua các lần khởi động lại và tác vụ định kỳ, rồi mới xem kết quả. Trong 40 mô hình, mô hình tốt nhất giải trọn 31% số lượt. Trong các lượt agent báo hoàn thành, 76% đạt dưới 0,5 điểm. Tác giả nêu rõ giới hạn: không có mốc so sánh với con người, mỗi mô hình chỉ chạy với một bộ khung, và nhiều việc được làm khó thêm để nhắm vào một số mô hình.

**Lời khuyên cho architect:** Đừng dùng câu "đã xong" của agent làm điều kiện đóng ticket. Hãy kiểm tra trạng thái thật sau một lần khởi động lại và sau chu kỳ chạy định kỳ kế tiếp. Lỗi hay gặp trong nghiên cứu là cấu hình sửa tay trên máy bị mất khi khởi động lại, nên việc đưa mọi cấu hình vào git có lợi cho cả người lẫn agent. Hãy để agent đề xuất thay đổi qua pull request, còn quyền xoá dữ liệu và đổi hạ tầng phải có người duyệt. Cách này chậm hơn nhưng giới hạn được thiệt hại. Về cách cô lập và kiểm soát quyền, xem thêm phần Netflix trong [bản tin 26/12](/posts/ban-tin-solution-architect-26-12-2026-debezium-postgres-ai-agent/).

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao tăng | Vì sao đáng xem |
|---|---|---|---|
| [NVIDIA/NOCA](https://github.com/NVIDIA/NOCA) | Python | 7.304 (tuần) | Agent điều khiển desktop, trình duyệt và terminal trên máy cô lập |
| [BitterSecurity/Decepticon](https://github.com/BitterSecurity/Decepticon) | Python | 5.795 (tuần) | Agent tự động cho red team; chỉ dùng trên hệ thống bạn được phép kiểm thử |
| [Panniantong/Agent-Reach](https://github.com/Panniantong/Agent-Reach) | Python | 5.726 (tuần) | CLI giúp agent đọc và tìm trên mạng xã hội; nên xem điều khoản của từng trang trước khi dùng |
| [anthropics/sandbox-runtime](https://github.com/anthropics/sandbox-runtime) | TypeScript | 1.054 (tuần) | Giới hạn quyền truy cập file và mạng của tiến trình ở mức hệ điều hành, không cần container |
| [infiniflow/ragflow](https://github.com/infiniflow/ragflow) | Go | 273 (ngày) | Engine RAG, nay mở rộng thành nơi lưu ngữ cảnh cho agent |

Bốn repo đầu lấy từ [bản chụp tuần của gitstock ngày 29/12](https://gitstock.org/trending/weekly/2026-12-29). RAGFlow lấy từ [bảng trending ngày](https://gitstock.org/trending) cùng hôm, vì phần lớn bảng tuần đã xuất hiện trong các bản tin trước.
