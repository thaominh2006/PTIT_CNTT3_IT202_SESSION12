USE social_network_pro;

CREATE OR REPLACE VIEW v_public_users AS
SELECT user_id, username, full_name, created_at
FROM users;

CREATE OR REPLACE VIEW v_user_activity AS
SELECT 
    u.user_id,
    u.username,
    COUNT(DISTINCT p.post_id) AS total_posts,
    COUNT(DISTINCT c.comment_id) AS total_comments,
    COUNT(DISTINCT l.post_id) AS total_likes
FROM users u
LEFT JOIN posts p ON u.user_id = p.user_id
LEFT JOIN comments c ON u.user_id = c.user_id
LEFT JOIN likes l ON u.user_id = l.user_id
GROUP BY u.user_id, u.username;

CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_posts_user_id ON posts(user_id);
CREATE INDEX idx_comments_post_id ON comments(post_id);
CREATE INDEX idx_likes_post_user ON likes(post_id, user_id);
CREATE INDEX idx_friends_user_friend ON friends(user_id, friend_id);

-- Đổi delimiter để tạo stored procedure
DELIMITER $$

-- Procedure thêm người dùng mới
CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_email VARCHAR(100),
    IN p_password VARCHAR(255),
    IN p_fullname VARCHAR(100)
)
BEGIN
    INSERT INTO users(username, email, password, full_name, created_at)
    VALUES (p_username, p_email, p_password, p_fullname, NOW());
END$$

-- Procedure cập nhật thông tin người dùng
CREATE PROCEDURE sp_update_user(
    IN p_user_id INT,
    IN p_fullname VARCHAR(100),
    IN p_email VARCHAR(100)
)
BEGIN
    UPDATE users
    SET full_name = p_fullname,
        email = p_email
    WHERE user_id = p_user_id;
END$$

-- Procedure tạo bài viết mới
CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN
    IF p_content IS NOT NULL AND LENGTH(p_content) > 0 THEN
        INSERT INTO posts(user_id, content, created_at)
        VALUES (p_user_id, p_content, NOW());
    END IF;
END$$

-- Procedure thêm bình luận cho bài viết
CREATE PROCEDURE sp_add_comment(
    IN p_post_id INT,
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN
    INSERT INTO comments(post_id, user_id, content, created_at)
    VALUES (p_post_id, p_user_id, p_content, NOW());
END$$

-- Procedure xử lý thích bài viết (tránh like trùng)
CREATE PROCEDURE sp_like_post(
    IN p_post_id INT,
    IN p_user_id INT
)
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM likes
        WHERE post_id = p_post_id AND user_id = p_user_id
    ) THEN
        INSERT INTO likes(post_id, user_id)
        VALUES (p_post_id, p_user_id);
    END IF;
END$$

-- Procedure gửi yêu cầu kết bạn
CREATE PROCEDURE sp_add_friend(
    IN p_user_id INT,
    IN p_friend_id INT
)
BEGIN
    INSERT INTO friends(user_id, friend_id, status)
    VALUES (p_user_id, p_friend_id, 'pending');
END$$

-- Procedure chấp nhận lời mời kết bạn
CREATE PROCEDURE sp_accept_friend(
    IN p_user_id INT,
    IN p_friend_id INT
)
BEGIN
    UPDATE friends
    SET status = 'accepted'
    WHERE user_id = p_friend_id AND friend_id = p_user_id;
END$$

-- Procedure đếm số bài viết của một người dùng
CREATE PROCEDURE sp_count_posts(
    IN p_user_id INT,
    OUT total_posts INT
)
BEGIN
    SELECT COUNT(*) INTO total_posts
    FROM posts
    WHERE user_id = p_user_id;
END$$

-- Procedure gợi ý bạn bè dựa trên bạn của bạn
CREATE PROCEDURE sp_suggest_friends(
    IN p_user_id INT
)
BEGIN
    SELECT DISTINCT f2.friend_id AS suggested_user
    FROM friends f1
    JOIN friends f2 ON f1.friend_id = f2.user_id
    WHERE f1.user_id = p_user_id
      AND f2.friend_id != p_user_id
      AND f2.friend_id NOT IN (
          SELECT friend_id
          FROM friends
          WHERE user_id = p_user_id
      );
END$$

-- Procedure minh họa vòng lặp WHILE
CREATE PROCEDURE sp_demo_while(
    IN p_limit INT
)
BEGIN
    DECLARE i INT DEFAULT 1;
    WHILE i <= p_limit DO
        INSERT INTO posts(user_id, content, created_at)
        VALUES (1, CONCAT('Demo post ', i), NOW());
        SET i = i + 1;
    END WHILE;
END$$

-- Trả delimiter về mặc định
DELIMITER ;

-- Thêm dữ liệu người dùng mẫu
CALL sp_add_user('nam01', 'nam01@gmail.com', '123456', 'Nguyen Van Nam');
CALL sp_add_user('hoa02', 'hoa02@gmail.com', '123456', 'Tran Thi Hoa');

-- Tạo bài viết mẫu
CALL sp_create_post(1, 'Hello World');
CALL sp_create_post(2, 'My first post');

-- Thêm bình luận mẫu
CALL sp_add_comment(1, 2, 'Nice post!');
CALL sp_add_comment(2, 1, 'Welcome!');

-- Thực hiện lượt thích bài viết
CALL sp_like_post(1, 2);
CALL sp_like_post(2, 1);

-- Thực hiện kết bạn và chấp nhận kết bạn
CALL sp_add_friend(1, 2);
CALL sp_accept_friend(2, 1);

-- Đếm số bài viết của user 1
SET @total = 0;
CALL sp_count_posts(1, @total);
SELECT @total AS total_posts_user_1;

-- Hiển thị thông tin người dùng công khai
SELECT * FROM v_public_users;

-- Hiển thị thống kê hoạt động người dùng
SELECT * FROM v_user_activity;

-- Gợi ý bạn bè cho user 1
CALL sp_suggest_friends(1);

-- Tạo bài viết demo bằng vòng lặp
CALL sp_demo_while(3);

-- Hiển thị danh sách bình luận của bài viết 1
SELECT 
    c.comment_id,
    u.username,
    c.content,
    c.created_at
FROM comments c
JOIN users u ON c.user_id = u.user_id
WHERE c.post_id = 1
ORDER BY c.created_at;

-- Hiển thị danh sách người đã thích bài viết 1
SELECT u.username
FROM likes l
JOIN users u ON l.user_id = u.user_id
WHERE l.post_id = 1;

-- Hiển thị mỗi bài viết kèm tổng lượt thích và bình luận
SELECT 
    p.post_id,
    p.content,
    COUNT(DISTINCT l.post_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
GROUP BY p.post_id, p.content;

-- Hiển thị danh sách bài viết kèm tên người đăng theo thời gian mới nhất
SELECT
    p.post_id,
    u.username,
    p.content,
    p.created_at
FROM posts p
JOIN users u ON p.user_id = u.user_id
ORDER BY p.created_at DESC;