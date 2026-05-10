package com.wxapp.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import java.time.LocalDateTime;
import lombok.Data;

@Data
@TableName("group_invite_code")
public class GroupInviteCode {
  @TableId(type = IdType.AUTO)
  private Long id;
  private Long groupId;
  private String code;
  private Long creatorUserId;
  private LocalDateTime createdAt;
}
