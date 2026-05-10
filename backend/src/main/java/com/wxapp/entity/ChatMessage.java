package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import java.time.LocalDateTime;
import lombok.Data;

@Data
@TableName("chat_message")
public class ChatMessage {
  @TableId(type = IdType.AUTO)
  private Long id;
  private Long senderId;
  private Long receiverUserId;
  private Long groupId;
  private String content;
  private LocalDateTime createdAt;
}
