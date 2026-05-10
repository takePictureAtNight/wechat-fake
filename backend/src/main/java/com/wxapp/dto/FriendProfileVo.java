package com.wxapp.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.Data;

@Data
public class FriendProfileVo {
  private Long userId;
  private String username;
  private String nickname;
  private String avatarUrl;

  @JsonProperty("friend")
  private boolean friend;
}
