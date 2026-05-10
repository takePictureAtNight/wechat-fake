package com.wxapp.dto;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class UserBriefVo {
  private Long id;
  private String username;
  private String nickname;
  /** 头像 URL（可能为相对路径） */
  private String avatarUrl;
}
