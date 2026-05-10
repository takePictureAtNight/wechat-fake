package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import java.time.LocalDateTime;
import lombok.Data;

@Data
@TableName("friend_request")
public class FriendRequest {
  @TableId(type = IdType.AUTO)
  private Long id;
  private Long fromUserId;
  private Long toUserId;
  /** PENDING, ACCEPTED, REJECTED */
  private String status;
  private LocalDateTime createdAt;
}
