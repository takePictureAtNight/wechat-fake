package com.wxapp.dto;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class GroupMemberVo {
  private Long userId;
  private String username;
  private String nickname;
  /** OWNER, MEMBER */
  private String roleInGroup;
}

