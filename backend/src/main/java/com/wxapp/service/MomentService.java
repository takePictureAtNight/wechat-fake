package com.wxapp.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.wxapp.common.BusinessException;
import com.wxapp.common.SecurityUtil;
import com.wxapp.dto.MomentVo;
import com.wxapp.dto.PostMomentRequest;
import com.wxapp.entity.Moment;
import com.wxapp.entity.MomentVisibleGroup;
import com.wxapp.entity.SysUser;
import com.wxapp.mapper.MomentMapper;
import com.wxapp.mapper.MomentVisibleGroupMapper;
import com.wxapp.mapper.SysUserMapper;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

@Service
public class MomentService {
  private static final ObjectMapper JSON = new ObjectMapper();
  private final MomentMapper momentMapper;
  private final MomentVisibleGroupMapper momentVisibleGroupMapper;
  private final SysUserMapper userMapper;
  private final GroupService groupService;

  public MomentService(
      MomentMapper momentMapper,
      MomentVisibleGroupMapper momentVisibleGroupMapper,
      SysUserMapper userMapper,
      GroupService groupService) {
    this.momentMapper = momentMapper;
    this.momentVisibleGroupMapper = momentVisibleGroupMapper;
    this.userMapper = userMapper;
    this.groupService = groupService;
  }

  @Transactional
  public MomentVo post(PostMomentRequest req) {
    Long me = SecurityUtil.currentUser().getUserId();
    String v = req.getVisibility().toUpperCase();
    if (!List.of("ALL", "SELF", "GROUPS").contains(v)) {
      throw new BusinessException(400, "visibility 无效");
    }
    if ("GROUPS".equals(v)) {
      if (req.getVisibleGroupIds() == null || req.getVisibleGroupIds().isEmpty()) {
        throw new BusinessException(400, "请选择可见群");
      }
      for (Long gid : req.getVisibleGroupIds()) {
        groupService.requireMember(gid, me);
      }
    }
    String content = req.getContent() == null ? "" : req.getContent().trim();
    List<String> imageUrls = normalizeImageUrls(req.getImageUrls());
    if (!StringUtils.hasText(content) && imageUrls.isEmpty()) {
      throw new BusinessException(400, "动态内容和图片不能都为空");
    }
    Moment m = new Moment();
    m.setUserId(me);
    m.setContent(content);
    m.setImageUrls(toJson(imageUrls));
    m.setVisibility(v);
    m.setCreatedAt(LocalDateTime.now());
    momentMapper.insert(m);
    if ("GROUPS".equals(v)) {
      for (Long gid : req.getVisibleGroupIds()) {
        MomentVisibleGroup row = new MomentVisibleGroup();
        row.setMomentId(m.getId());
        row.setGroupId(gid);
        momentVisibleGroupMapper.insert(row);
      }
    }
    return toVo(m, me);
  }

  public List<MomentVo> feed() {
    Long me = SecurityUtil.currentUser().getUserId();
    List<Moment> list = momentMapper.listVisibleForUser(me);
    return list.stream().map(m -> toVo(m, me)).collect(Collectors.toList());
  }

  @Transactional
  public void delete(Long momentId) {
    Long me = SecurityUtil.currentUser().getUserId();
    Moment m = momentMapper.selectById(momentId);
    if (m == null) {
      throw new BusinessException(404, "动态不存在");
    }
    if (!m.getUserId().equals(me)) {
      throw new BusinessException(403, "只能删除自己的动态");
    }
    momentMapper.deleteById(momentId);
  }

  private MomentVo toVo(Moment m, Long viewer) {
    MomentVo vo = new MomentVo();
    vo.setId(m.getId());
    vo.setUserId(m.getUserId());
    vo.setContent(m.getContent());
    vo.setImageUrls(parseImageUrls(m.getImageUrls()));
    vo.setCreatedAt(m.getCreatedAt());
    SysUser author = userMapper.selectById(m.getUserId());
    vo.setAuthorNickname(author != null ? author.getNickname() : "");
    vo.setAuthorAvatarUrl(author != null ? author.getAvatarUrl() : null);

    boolean isAuthor = viewer != null && viewer.equals(m.getUserId());
    if (isAuthor) {
      vo.setVisibility(m.getVisibility());
      if ("GROUPS".equals(m.getVisibility())) {
        List<MomentVisibleGroup> rows =
            momentVisibleGroupMapper.selectList(
                Wrappers.lambdaQuery(MomentVisibleGroup.class)
                    .eq(MomentVisibleGroup::getMomentId, m.getId()));
        vo.setVisibleGroupIds(
            rows.stream().map(MomentVisibleGroup::getGroupId).collect(Collectors.toList()));
      } else {
        vo.setVisibleGroupIds(List.of());
      }
    } else {
      // 对谁可见只给作者自己看，避免在他人客户端展示/泄露
      vo.setVisibility(null);
      vo.setVisibleGroupIds(null);
    }
    return vo;
  }

  private List<String> normalizeImageUrls(List<String> input) {
    if (input == null || input.isEmpty()) {
      return List.of();
    }
    List<String> out = new ArrayList<>();
    for (String u : input) {
      if (!StringUtils.hasText(u)) {
        continue;
      }
      out.add(u.trim());
      if (out.size() >= 9) {
        break;
      }
    }
    return out;
  }

  private String toJson(List<String> list) {
    try {
      return JSON.writeValueAsString(list == null ? List.of() : list);
    } catch (Exception e) {
      throw new BusinessException(500, "动态图片保存失败");
    }
  }

  private List<String> parseImageUrls(String raw) {
    if (!StringUtils.hasText(raw)) {
      return List.of();
    }
    try {
      return JSON.readValue(raw, new TypeReference<List<String>>() {});
    } catch (Exception e) {
      return List.of();
    }
  }
}
