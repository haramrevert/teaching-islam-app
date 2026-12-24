-- One learner's points in one week. `member` is a hash of a random number that only the
-- phone knows. league and room are null for someone who is only in private groups.
CREATE TABLE entry (
  member TEXT NOT NULL,
  week TEXT NOT NULL,
  name TEXT NOT NULL,
  points INTEGER NOT NULL,
  league INTEGER,
  room INTEGER,
  PRIMARY KEY (member, week)
) WITHOUT ROWID;
CREATE INDEX entry_board ON entry (week, league, room);

-- Who is in which private group. A group exists as long as it has a member.
CREATE TABLE membership (
  code TEXT NOT NULL,
  member TEXT NOT NULL,
  PRIMARY KEY (code, member)
) WITHOUT ROWID;
CREATE INDEX membership_member ON membership (member);
