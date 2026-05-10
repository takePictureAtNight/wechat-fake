package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import java.time.LocalDateTime;
import lombok.Data;

@Data
@TableName("friend_link")
public class FriendLink {
  @TableId(type = IdType.AUTO)
  private Long id;
  private Long userA;
  private Long userB;
  private LocalDateTime createdAt;
}
