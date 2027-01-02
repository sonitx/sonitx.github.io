---
layout: post
title: "Bản Tin Solution Architect ngày 02/01/2027: Claude gửi nhầm tiêu đề chat, Wasm, 40 triệu repo Git"
date: 2027-01-02 08:00:00 +0700
categories: ["Kiến trúc hệ thống", "Hệ phân tán", "AI system"]
description: "Bản tin Solution Architect 02/01: Claude gửi nhầm tiêu đề chat cho Sift, trình biên dịch Wasm có chứng minh, xoá dữ liệu phân tán và 40 triệu repo Git."
highlights:
  - "Script bên thứ ba đọc được cả tiêu đề trang, nên đừng để nội dung người dùng nhập lọt vào đó hay URL."
  - "Khi AI viết chứng minh hay test, con người phải viết và khoá đặc tả, vì đặc tả sai khiến kết quả xanh vô nghĩa."
  - "Xoá dữ liệu khách hàng là một quy trình qua nhiều hệ thống, và phải chạy lại sau mỗi lần khôi phục từ backup."
telegram:
  hook: "Hôm nay: Claude gửi nhầm tiêu đề chat cho bên thứ ba, vì sao dữ liệu đã xoá vẫn quay lại, và cách Cloudflare chứa 40 triệu repo Git."
  items:
    - icon: "🕵️"
      title: "Claude gửi nhầm tiêu đề chat cho công ty chống gian lận"
      text: "Anthropic xác nhận bản web và máy tính đã gửi tiêu đề chat cho Sift từ tháng 6/2024 đến tháng 12/2026. Hãng nói toàn văn hội thoại không bị gửi."
      tip: "Khởi động lại Claude Desktop, tải lại tab web và cập nhật app điện thoại."
    - icon: "🗑️"
      title: "Xoá khách hàng trong database chưa phải là xoá xong"
      text: "Bản sao còn nằm ở cache, công cụ tìm kiếm, file xuất và backup. Một cập nhật đến muộn cũng có thể làm bản ghi đã xoá xuất hiện trở lại."
      tip: "Lập danh sách mọi nơi chứa bản sao trước khi viết code xoá."
    - icon: "🗂️"
      title: "Cloudflare chứa hơn 40 triệu repo Git bằng cách tách nhỏ"
      text: "Mỗi repo có một máy chủ nhỏ kèm database SQLite riêng. Khi bị giới hạn 128 MB bộ nhớ, đội viết lại phần xử lý để đọc dữ liệu theo từng đoạn."
      tip: "Xử lý theo luồng trước khi nghĩ đến việc đổi ngôn ngữ."
  more:
    - "🧩 AI viết 50.000 dòng chứng minh cho trình biên dịch Wasm, nhưng người phải viết đặc tả"
    - "🖊️ Chương trình Python 365 byte xoay bút giỏi hơn một mạng nơ-ron"
    - "⭐ 5 repo GitHub đáng chú ý"
---

Năm bài hôm nay xoay quanh một câu hỏi: **ranh giới của hệ thống nằm ở đâu, và ai đang giữ nó?** Claude để tiêu đề chat đi qua ranh giới sang một nhà cung cấp chống gian lận trong hơn hai năm. Một trình biên dịch WebAssembly cho thấy AI viết được phần chứng minh, nhưng ranh giới giữa đúng và sai vẫn phải do người đặt ra. Yêu cầu xoá dữ liệu thường dừng ở database chính, trong khi bản sao nằm rải rác nhiều nơi. Cloudflare đi hướng ngược lại: vẽ ranh giới thật nhỏ, mỗi repo Git một máy chủ riêng. Bài cuối hỏi khi nào một đoạn code ngắn thay được mạng nơ-ron. Sau đó là 5 repo GitHub.

## 1. Claude gửi nhầm tiêu đề chat cho Sift từ năm 2024

Ngày 31/12, nhà nghiên cứu David Bellamy công bố [file cache của Claude Desktop](https://github.com/DavidBellamy/claude-sift-beacon-evidence) cho thấy tiêu đề chat được gửi tới Sift, hãng chống gian lận, qua một tên miền con của Anthropic. [Anthropic sau đó xác nhận](https://support.claude.com/en/articles/19350237-chat-titles-and-location-data-erroneously-shared-with-our-fraud-prevention-provider) đã vô ý chia sẻ tiêu đề chat, dự án và artifact trên bản web và desktop, mọi gói, từ tháng 6/2024 đến tháng 12/2026. Một số người dùng di động còn bị chia sẻ vị trí. Theo hãng, toàn văn hội thoại không bị gửi; API, Claude Code trong terminal và các bản qua Bedrock, Vertex AI, Foundry không bị ảnh hưởng về tiêu đề. Sift đang xoá dữ liệu. Hãng chưa nêu nguyên nhân kỹ thuật hay số người bị ảnh hưởng.

**Lời khuyên cho architect:** Nếu đội bạn dùng Claude, hãy khởi động lại bản desktop, tải lại tab web và cập nhật app di động lên 1.260709 trở lên. Sau đó xem lại chính sản phẩm của mình: script chống gian lận, analytics hay ghi phiên đều có thể đọc tiêu đề trang và URL. Hãy dùng tiêu đề trung tính ở trang nhạy cảm, và lập danh sách trường được phép gửi cho từng nhà cung cấp. Kiểm thử tự động nên nhập một chuỗi đánh dấu rồi tìm nó trong lưu lượng đi ra. Đánh đổi là hệ thống chống gian lận có ít tín hiệu hơn. [Bản tin hôm qua](/posts/ban-tin-solution-architect-01-01-2027-nist-p256-codex-clickhouse/) có trường hợp tương tự ở Codex của OpenAI.

## 2. Unute: AI viết chứng minh, con người giữ đặc tả

[Bài báo trên arXiv](https://arxiv.org/abs/2612.42643) (26/12) giới thiệu Unute, được nhóm tác giả gọi là trình biên dịch WebAssembly đầu tiên được kiểm chứng hình thức. Lần đầu agent tự làm, chứng minh qua được máy kiểm tra nhưng vài định lý vô nghĩa vì điều kiện đầu vào không bao giờ thoả. Lần sau, nhóm tự viết trình biên dịch và mọi phát biểu định lý, khoá file đó lại, rồi để agent viết khoảng 50.000 dòng chứng minh với chi phí dưới 1.000 USD. Theo phép đo của nhóm trên SPEC CPU2006, bản nhanh chậm hơn mã gốc 1,18 lần, gần bằng wasm2c (1,13). Bản nhanh này vẫn dùng Clang hoặc GCC ở bước cuối.

**Lời khuyên cho architect:** Chưa nên thay runtime đang chạy, vì Unute mới hỗ trợ Wasm 1.0 và thiếu SIMD. Thứ dùng được ngay là cách chia việc. Khi giao agent viết code kèm test, hãy để người viết tiêu chí chấp nhận, đặt chúng ở nơi agent không có quyền sửa, và cho CI từ chối nếu file đó thay đổi. Hãy thêm phép thử ngược: cố tình cài lỗi vào code, nếu test vẫn xanh thì test đang không kiểm tra gì. Cái giá là công sức chuyển sang khâu viết đặc tả; nhóm này mất khoảng một tháng. Cách đó đáng làm với phân quyền, thanh toán, mã hoá. Xem thêm [REFLEX trong bản tin 28/12](/posts/ban-tin-solution-architect-28-12-2026-rate-limiting-canary-postgres/).

## 3. Xoá dữ liệu trong hệ phân tán: lệnh DELETE chỉ là bước đầu

[Nitish Anand Srivastava](https://databaseinternalmechanism.com/2027/01/01/distributed-data-deletion-engineering-tombstones-cdc-caches-restore-safe-erasure/) (01/01) mô tả tình huống quen thuộc: khách hàng đã bị xoá khỏi database nhưng vẫn hiện ra trong tìm kiếm, cache hoặc file xuất. Tác giả coi xoá là một chuỗi trạng thái, từ nhận yêu cầu, chặn truy cập, lan truyền, đến khi có bằng chứng hoàn tất. Yêu cầu xoá và sự kiện thông báo được ghi trong cùng một transaction nhờ outbox. Mỗi sự kiện mang phiên bản, để cập nhật đến muộn không làm bản ghi sống lại. Bài cũng nhắc rằng tombstone trong Kafka chỉ là dấu xoá, chưa phải xoá vật lý. Đây là hướng dẫn thiết kế, không kèm số đo thực tế và không phải tư vấn pháp lý.

**Lời khuyên cho architect:** Hãy bắt đầu bằng danh sách nơi chứa bản sao, gồm cả log, kho phân tích, nhà cung cấp và môi trường thử nghiệm. Chặn truy cập ngay khi nhận yêu cầu, rồi xoá dần ở phía sau. Lưu sổ các yêu cầu xoá tách khỏi database chính, vì sau khi khôi phục backup bạn phải áp lại chúng trước khi mở cho người dùng. Đánh đổi là thêm một quy trình phải giám sát, và chính sổ đó cũng cần chứa ít dữ liệu cá nhân nhất có thể. Nếu dùng CDC, hãy đối soát định kỳ thay vì tin rằng mọi sự kiện đều tới; [lỗi Debezium ngày 26/12](/posts/ban-tin-solution-architect-26-12-2026-debezium-postgres-ai-agent/) là một ví dụ.

## 4. Cloudflare chứa hơn 40 triệu repo Git, mỗi repo một máy chủ nhỏ

[Cloudflare kể lại](https://blog.cloudflare.com/scaling-artifacts-to-40-million-repos/) (10/12, cũ hơn 7 ngày) cách dịch vụ Artifacts tăng khoảng 5 lần trong 90 ngày, lên hơn 40 triệu repo. Agent tạo ra rất nhiều repo nhỏ, trung vị khoảng 120 KB. Mỗi repo nằm trong một Durable Object: máy chủ đơn luồng kèm SQLite, gần như không tốn khi rảnh. Vì lệnh ghi được xử lý lần lượt, không cần dịch vụ khoá riêng. Engine đầu tiên viết bằng Zig đụng trần 128 MB bộ nhớ. Nguyên nhân không nằm ở ngôn ngữ mà ở chỗ chưa xử lý theo luồng từ đầu đến cuối, nên đội viết lại bằng TypeScript. Số liệu do hãng tự công bố; độ trễ đọc chỉ có trung vị 42 ms, không có p99.

**Lời khuyên cho architect:** Mô hình mỗi thực thể một đơn vị xử lý hợp khi dữ liệu chia được thành nhiều phần nhỏ, độc lập, như tài liệu, phiên chat hoặc giỏ hàng. Nó không hợp khi có một thực thể rất nóng, hoặc khi bạn thường xuyên truy vấn ngang qua mọi thực thể; lúc đó cần thêm một kho tổng hợp riêng. Trước khi đổi ngôn ngữ vì thiếu bộ nhớ, hãy kiểm tra xem bộ nhớ có tăng theo kích thước request không. Cách chuyển đổi cũng đáng học: hai engine dùng chung bảng dữ liệu, chạy song song và được bật theo từng thao tác bằng feature flag, nên quay lui không cần chuyển dữ liệu.

## 5. Khi vài trăm byte code thắng một mạng nơ-ron

[Jiayi Weng](https://trinkle23897.github.io/beating-neural-nets/) (24/12, cập nhật 28/12) cho coding agent viết và sửa chương trình dựa trên phản hồi, không dùng mạng nơ-ron hay gradient. Trong mô phỏng xoay bút bằng bàn tay robot của Unitree, một chương trình Python 365 byte thành công 89,2% trên 1.024 lần thử, so với 6,9% của bộ điều khiển dùng mạng nơ-ron. Trên ImageNet, 237 dòng Python đạt 66,0% top-1, vượt AlexNet (56,5%) nhưng thua ResNet-18 (69,8%). Kết quả không thắng đều: cách này kém mạng tích chập trên nhiều bài thị giác khác, và thua Agent57 ở 37 trên 57 game Atari. Đây là số liệu do tác giả tự đo, và nhiều phép so sánh không cùng điều kiện.

**Lời khuyên cho architect:** Trước khi dựng hạ tầng phục vụ mô hình, hãy cho agent thử viết một bản quy tắc thuần code làm mốc so sánh. Cách này hợp khi có thước đo tự động rõ ràng và chạy thử rẻ, chẳng hạn định tuyến, lập lịch, lọc sơ bộ hoặc điều khiển trong mô phỏng. Lợi ích là triển khai đơn giản và có thể đọc, kiểm thử được. Mặt trái là agent dễ viết code khớp quá sát bộ thử, nên hãy giữ riêng một tập dữ liệu mà agent không thấy và chỉ chấm ở bước cuối. Với ngôn ngữ tự nhiên hoặc ảnh đa dạng, mô hình học máy vẫn là lựa chọn hợp lý hơn.

## 5 repo GitHub đáng chú ý trong tuần

| Repo | Ngôn ngữ | Sao tăng trong ngày (tổng) | Vì sao đáng xem |
|---|---|---|---|
| [google/osv-scanner](https://github.com/google/osv-scanner) | Go | 160 (12.607) | Quét lỗ hổng trong thư viện phụ thuộc và container, kiểm tra giấy phép, có chế độ offline; giấy phép Apache-2.0 |
| [NVIDIA/SkillEvaluator](https://github.com/NVIDIA/SkillEvaluator) | Python | 153 (5.822) | Kiểm tra skill cho agent và đo agent làm tốt hơn hay kém đi khi có skill; còn ở mức thử nghiệm |
| [huggingface/speech-to-speech](https://github.com/huggingface/speech-to-speech) | Python | 225 (14.729) | Trợ lý giọng nói chạy trên máy của bạn, tương thích giao thức OpenAI Realtime, thay được từng khâu |
| [AlexsJones/llmfit](https://github.com/AlexsJones/llmfit) | Rust | 37 (42.445) | Đọc cấu hình máy rồi ước tính mô hình mở nào chạy được và nhanh cỡ nào; giấy phép MIT |
| [t8y2/motty](https://github.com/t8y2/motty) | Go | 160 (6.877) | Gộp SSH, SFTP, chuyển tiếp cổng và remote desktop trong một ứng dụng không dùng Electron |

Cả năm repo lấy từ [bảng trending ngày của gitstock](https://gitstock.org/trending), số liệu chụp ngày 01/01/2027. [Bảng tuần cùng ngày](https://gitstock.org/trending/weekly/2027-01-01) gần như chỉ còn các repo đã có trong những bản tin trước.
