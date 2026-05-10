package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import java.time.LocalDateTime;
import lombok.Data;

@Data
@TableName("chat_group")
public class ChatGroup {
  @TableId(type = IdType.AUTO)
  private Long id;
  private String name;
  private Long ownerUserId;
  private String avatarUrl;
  private LocalDateTime createdAt;
}
