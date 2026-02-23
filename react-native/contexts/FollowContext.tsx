import React, { createContext, useContext, useState, ReactNode } from 'react';

interface FollowContextType {
  followers: string[];
  following: string[];
  followUser: (userId: string) => void;
  unfollowUser: (userId: string) => void;
}

const FollowContext = createContext<FollowContextType | undefined>(undefined);

export const FollowProvider = ({ children }: { children: ReactNode }) => {
  const [followers, setFollowers] = useState<string[]>([]);
  const [following, setFollowing] = useState<string[]>([]);

  const followUser = (userId: string) => {
    if (!following.includes(userId)) {
      setFollowing([...following, userId]);
    }
  };

  const unfollowUser = (userId: string) => {
    setFollowing(following.filter(id => id !== userId));
  };

  return (
    <FollowContext.Provider
      value={{
        followers,
        following,
        followUser,
        unfollowUser,
      }}
    >
      {children}
    </FollowContext.Provider>
  );
};

export const useFollow = () => {
  const context = useContext(FollowContext);
  if (!context) {
    throw new Error('useFollow must be used within FollowProvider');
  }
  return context;
};
